package com.vaultsync.launcher

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.ByteArrayInputStream
import java.io.File
import java.io.InputStream
import java.security.MessageDigest
import javax.crypto.spec.SecretKeySpec

/**
 * Streams from pipes and from some content providers return fewer bytes per
 * read() than asked for. Block hashing and local versioning must still cut the
 * file at the same offsets as the upload (block index * block size).
 *
 * Pure JVM tests. Run with: ./gradlew :vaultsync_launcher:testDebugUnitTest
 */
class ShortReadStreamTest {

    @get:Rule
    val tempFolder = TemporaryFolder()

    private val crypto = CryptoEngine()
    private val secretKey = SecretKeySpec(ByteArray(32) { (it * 7).toByte() }, "AES")

    /** Hands out at most [chunk] bytes per read(), like a pipe does. */
    private class ShortReadInputStream(data: ByteArray, private val chunk: Int) : InputStream() {
        private val inner = ByteArrayInputStream(data)
        override fun read(): Int = inner.read()
        override fun read(b: ByteArray, off: Int, len: Int): Int =
            inner.read(b, off, minOf(len, chunk))
    }

    private fun sample(size: Int) = ByteArray(size).also { java.util.Random(42).nextBytes(it) }

    /** The block hashes the upload produces: blocks cut at index * blockSize. */
    private fun alignedHashes(data: ByteArray, key: SecretKeySpec?): List<String> {
        val blockSize = CryptoEngine.getBlockSize(data.size.toLong())
        val encrypted = ByteArray(CryptoEngine.getEncryptedBlockSize(data.size.toLong()))
        return (data.indices step blockSize).map { start ->
            val block = data.copyOfRange(start, minOf(start + blockSize, data.size))
            if (key == null) crypto.calculateHash(block, block.size)
            else crypto.calculateHash(encrypted, crypto.encryptBlock(block, block.size, key, encrypted))
        }
    }

    @Test
    fun `readBlock fills the buffer across short reads`() {
        val data = sample(1000)
        val buffer = ByteArray(300)
        val stream = ShortReadInputStream(data, 7)

        assertEquals(300, readBlock(stream, buffer))
        assertArrayEquals(data.copyOfRange(0, 300), buffer)
        assertEquals(300, readBlock(stream, buffer))
        assertEquals(300, readBlock(stream, buffer))
        assertEquals(100, readBlock(stream, buffer))
        assertArrayEquals(data.copyOfRange(900, 1000), buffer.copyOfRange(0, 100))
        assertEquals(-1, readBlock(stream, buffer))
    }

    @Test
    fun `hashStreamBlocks matches the upload's block layout with short reads`() {
        // 600 KB: two full 256 KB blocks and a partial one, read 64 KB at a time.
        val data = sample(600 * 1024 + 123)
        for (key in listOf(secretKey, null)) {
            val digest = MessageDigest.getInstance("SHA-256")
            val hashes = hashStreamBlocks(ShortReadInputStream(data, 65536), key, data.size.toLong(), crypto, digest)

            assertEquals(alignedHashes(data, key), hashes)
            assertArrayEquals(MessageDigest.getInstance("SHA-256").digest(data), digest.digest())
        }
    }

    @Test
    fun `hashStreamBlocks uses 1 MB blocks for large files`() {
        val data = sample(10 * 1024 * 1024 + 5000)
        val hashes = hashStreamBlocks(ShortReadInputStream(data, 65536), secretKey, data.size.toLong(), crypto)

        assertEquals(11, hashes.size)
        assertEquals(alignedHashes(data, secretKey), hashes)
    }

    @Test
    fun `extractModifiedBlocks saves aligned blocks from a short-reading stream`() {
        val data = sample(11 * 1048576)
        val versionStore = tempFolder.newFolder("versions")
        val manager = VersionBlockManager(versionStore.absolutePath)

        val ok = manager.extractModifiedBlocks(
            ShortReadInputStream(data, 65536), data.size.toLong(), mapOf(1 to true, 7 to true)
        )

        assertTrue(ok)
        for (index in listOf(1, 7)) {
            val block = data.copyOfRange(index * 1048576, (index + 1) * 1048576)
            val stored = File(versionStore, crypto.calculateHash(block, block.size))
            assertTrue("block $index missing from the version store", stored.exists())
            assertArrayEquals(block, stored.readBytes())
        }
        assertEquals(2, versionStore.listFiles()!!.size)
    }
}
