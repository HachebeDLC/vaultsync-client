package com.vaultsync.launcher

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.nio.channels.FileChannel
import java.nio.file.StandardOpenOption
import java.security.MessageDigest
import java.util.Base64
import javax.crypto.spec.SecretKeySpec

/**
 * Block format 2 (NEOSYN2, AES-256-GCM) against the server's reference vectors
 * (app/services/block_crypto.py), and through the stream helpers the upload,
 * download and hashing paths use. Pure JVM.
 */
class BlockFormatV2Test {

    @get:Rule
    val tempFolder = TemporaryFolder()

    private val vectors: String =
        javaClass.classLoader!!.getResource("block_v2.json")!!.readText()
    private val keyBytes: ByteArray =
        Base64.getUrlDecoder().decode(Regex("\"master_key_base64url\": \"([^\"]+)\"").find(vectors)!!.groupValues[1])
    private val secretKey = SecretKeySpec(keyBytes.copyOf(32), "AES")
    private val crypto = CryptoEngine()

    private fun plaintext(n: Int) = ByteArray(n) { ((it * 7 + 3) and 0xFF).toByte() }
    private fun sha256(b: ByteArray, len: Int = b.size): String =
        MessageDigest.getInstance("SHA-256").apply { update(b, 0, len) }.digest().toHex()

    private data class Case(val len: Int, val index: Int, val blockLen: Int, val sha: String, val hex: String?)

    private fun cases(): List<Case> =
        Regex("\\{[^{}]*\"plaintext_len\"[^{}]*\\}").findAll(vectors).map { m ->
            fun field(name: String) = Regex("\"$name\": \"?([0-9a-f]+)\"?").find(m.value)?.groupValues?.get(1)
            Case(field("plaintext_len")!!.toInt(), field("index")!!.toInt(), field("block_len")!!.toInt(),
                field("block_sha256")!!, field("block_hex"))
        }.toList()

    @Test
    fun `derived keys match the reference`() {
        val v2 = BlockCipherV2(keyBytes)
        assertEquals(Regex("\"enc_key_hex\": \"([0-9a-f]+)\"").find(vectors)!!.groupValues[1], v2.encKey.toHex())
        assertEquals(Regex("\"nonce_key_hex\": \"([0-9a-f]+)\"").find(vectors)!!.groupValues[1], v2.nonceKey.toHex())
    }

    @Test
    fun `every reference vector encrypts and decrypts identically`() {
        val all = cases()
        assertEquals(8, all.size)
        for (c in all) {
            val out = ByteArray(c.len + BlockCipherV2.OVERHEAD)
            val n = crypto.encryptBlock(plaintext(c.len), c.len, secretKey, out, c.index, 2)
            assertEquals("length of ${c.len}@${c.index}", c.blockLen, n)
            assertEquals("hash of ${c.len}@${c.index}", c.sha, sha256(out, n))
            c.hex?.let { assertEquals(it, out.copyOf(n).toHex()) }
            val back = ByteArray(c.len + 32)
            val m = crypto.decryptBlock(out, n, secretKey, back, c.index)
            assertArrayEquals(plaintext(c.len), back.copyOf(m))
        }
    }

    @Test
    fun `a changed, moved or foreign block fails`() {
        val data = plaintext(5000)
        val out = ByteArray(5000 + BlockCipherV2.OVERHEAD)
        val n = crypto.encryptBlock(data, data.size, secretKey, out, 3, 2)
        val back = ByteArray(5100)
        fun expectFailure(block: ByteArray, key: SecretKeySpec, index: Int) {
            try {
                crypto.decryptBlock(block, n, key, back, index)
                fail("expected an authentication failure")
            } catch (e: IllegalStateException) {
                assertTrue(e.message!!.contains("authentication"))
            }
        }
        expectFailure(out.copyOf().also { it[100] = (it[100].toInt() xor 1).toByte() }, secretKey, 3)
        expectFailure(out, secretKey, 2)
        expectFailure(out, SecretKeySpec(ByteArray(32), "AES"), 3)
    }

    @Test
    fun `format 1 is unchanged`() {
        val data = plaintext(1000)
        val out = ByteArray(1000 + CryptoEngine.OVERHEAD)
        val n = crypto.encryptBlock(data, data.size, secretKey, out)
        assertEquals("NEOSYNC", String(out, 0, 7))
        val back = ByteArray(1100)
        assertArrayEquals(data, back.copyOf(crypto.decryptBlock(out, n, secretKey, back, 9)))
    }

    /** What the upload sends and the server stores: blocks at index * blockSize. */
    private fun encryptFile(data: ByteArray, format: Int): ByteArray {
        val bs = CryptoEngine.getBlockSize(data.size.toLong())
        val buf = ByteArray(CryptoEngine.getEncryptedBlockSize(data.size.toLong(), format))
        val out = ByteArrayOutputStream()
        var index = 0
        var start = 0
        while (start < data.size) {
            val block = data.copyOfRange(start, minOf(start + bs, data.size))
            out.write(buf, 0, crypto.encryptBlock(block, block.size, secretKey, buf, index, format))
            index++
            start += bs
        }
        return out.toByteArray()
    }

    private class ShortReads(data: ByteArray) : InputStream() {
        private val inner = ByteArrayInputStream(data)
        override fun read() = inner.read()
        override fun read(b: ByteArray, off: Int, len: Int) = inner.read(b, off, minOf(len, 65536))
    }

    @Test
    fun `a format 2 stream decrypts, across short reads`() {
        val data = java.util.Random(7).let { r -> ByteArray(600_000).also { r.nextBytes(it) } }
        val blob = encryptFile(data, 2)
        assertEquals(600_000 + 3 * BlockCipherV2.OVERHEAD, blob.size)
        val out = tempFolder.newFile("out")
        FileChannel.open(out.toPath(), StandardOpenOption.WRITE).use { ch ->
            decryptEncryptedStream(ShortReads(blob), ch, secretKey, crypto, null, data.size.toLong(), 2)
        }
        assertArrayEquals(data, out.readBytes())
    }

    @Test
    fun `a format 2 stream with two blocks swapped fails`() {
        val data = java.util.Random(8).let { r -> ByteArray(600_000).also { r.nextBytes(it) } }
        val blob = encryptFile(data, 2)
        val ebs = 262_144 + BlockCipherV2.OVERHEAD
        val swapped = blob.copyOfRange(ebs, 2 * ebs) + blob.copyOfRange(0, ebs) + blob.copyOfRange(2 * ebs, blob.size)
        val out = tempFolder.newFile("out")
        try {
            FileChannel.open(out.toPath(), StandardOpenOption.WRITE).use { ch ->
                decryptEncryptedStream(ByteArrayInputStream(swapped), ch, secretKey, crypto, null, data.size.toLong(), 2)
            }
            fail("expected an authentication failure")
        } catch (e: IllegalStateException) {
            assertTrue(e.message!!.contains("Block 0"))
        }
    }

    @Test
    fun `a format 2 patch download decrypts the right blocks`() {
        val data = java.util.Random(9).let { r -> ByteArray(600_000).also { r.nextBytes(it) } }
        val blob = encryptFile(data, 2)
        val ebs = 262_144 + BlockCipherV2.OVERHEAD
        val patch = blob.copyOfRange(ebs, 2 * ebs) + blob.copyOfRange(2 * ebs, blob.size)
        val out = tempFolder.newFile("out").apply { writeBytes(ByteArray(600_000)) }
        FileChannel.open(out.toPath(), StandardOpenOption.WRITE).use { ch ->
            decryptEncryptedStream(ByteArrayInputStream(patch), ch, secretKey, crypto, listOf(1, 2), data.size.toLong(), 2)
        }
        assertArrayEquals(data.copyOfRange(262_144, 600_000), out.readBytes().copyOfRange(262_144, 600_000))
    }

    @Test
    fun `format 2 block hashes are the hashes of the uploaded blocks`() {
        val data = java.util.Random(10).let { r -> ByteArray(600_000).also { r.nextBytes(it) } }
        val blob = encryptFile(data, 2)
        val ebs = 262_144 + BlockCipherV2.OVERHEAD
        val expected = (blob.indices step ebs).map { sha256(blob.copyOfRange(it, minOf(it + ebs, blob.size))) }
        assertEquals(expected, hashStreamBlocks(ShortReads(data), secretKey, data.size.toLong(), crypto, null, 2))
    }
}
