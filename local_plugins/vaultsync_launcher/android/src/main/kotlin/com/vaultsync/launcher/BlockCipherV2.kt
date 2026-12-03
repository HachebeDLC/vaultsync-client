package com.vaultsync.launcher

import javax.crypto.AEADBadTagException
import javax.crypto.Cipher
import javax.crypto.Mac
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.SecretKeySpec

/**
 * Block format 2 (`NEOSYN2`): magic(7) + nonce(12) + AES-256-GCM ciphertext +
 * tag(16), exactly [OVERHEAD] bytes larger than the plaintext block.
 *
 * - Keys derived from the 32-byte master key:
 *   K_enc = HMAC-SHA256(master, "vaultsync/v2/enc"),
 *   K_nonce = HMAC-SHA256(master, "vaultsync/v2/nonce").
 * - Convergent nonce, so delta sync still works:
 *   HMAC-SHA256(K_nonce, index_be64 || plaintext)[:12].
 * - AAD = magic || index_be64, so a block moved to another position fails.
 *
 * The server's app/services/block_crypto.py is the reference; the vectors in
 * src/test/resources/block_v2.json pin this class to it.
 *
 * A new Cipher per block on purpose: the nonce is deterministic, and JCE
 * providers refuse to re-initialise one GCM Cipher with a key and nonce it has
 * already encrypted with.
 */
internal class BlockCipherV2(masterKey: ByteArray) {
    companion object {
        const val MAGIC = "NEOSYN2"
        const val NONCE_SIZE = 12
        const val TAG_SIZE = 16
        const val OVERHEAD = 7 + NONCE_SIZE + TAG_SIZE // 35
        val MAGIC_BYTES: ByteArray = MAGIC.toByteArray(Charsets.US_ASCII)

        fun isV2(block: ByteArray, length: Int): Boolean {
            if (length < 7) return false
            for (i in 0 until 7) if (block[i] != MAGIC_BYTES[i]) return false
            return true
        }

        private fun hmac(key: ByteArray, vararg parts: ByteArray): ByteArray {
            val mac = Mac.getInstance("HmacSHA256")
            mac.init(SecretKeySpec(key, "HmacSHA256"))
            parts.forEach { mac.update(it) }
            return mac.doFinal()
        }

        private fun indexBytes(index: Int): ByteArray {
            val v = index.toLong()
            return ByteArray(8) { i -> (v ushr (56 - 8 * i)).toByte() }
        }
    }

    private val key32 = masterKey.copyOf(32)
    val encKey: ByteArray = hmac(key32, "vaultsync/v2/enc".toByteArray(Charsets.US_ASCII))
    val nonceKey: ByteArray = hmac(key32, "vaultsync/v2/nonce".toByteArray(Charsets.US_ASCII))

    private fun aad(index: Int) = MAGIC_BYTES + indexBytes(index)

    /** Encrypts plaintext[0, length) into [output]; returns the block's length. */
    fun encrypt(plaintext: ByteArray, length: Int, index: Int, output: ByteArray): Int {
        val mac = Mac.getInstance("HmacSHA256")
        mac.init(SecretKeySpec(nonceKey, "HmacSHA256"))
        mac.update(indexBytes(index))
        mac.update(plaintext, 0, length)
        val nonce = mac.doFinal().copyOf(NONCE_SIZE)

        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, SecretKeySpec(encKey, "AES"), GCMParameterSpec(TAG_SIZE * 8, nonce))
        cipher.updateAAD(aad(index))
        System.arraycopy(MAGIC_BYTES, 0, output, 0, 7)
        System.arraycopy(nonce, 0, output, 7, NONCE_SIZE)
        return 7 + NONCE_SIZE + cipher.doFinal(plaintext, 0, length, output, 7 + NONCE_SIZE)
    }

    /**
     * Decrypts block[0, length) into [output]; returns the plaintext length.
     * Throws if the block was changed, moved to another [index], or encrypted
     * with another key.
     */
    fun decrypt(block: ByteArray, length: Int, index: Int, output: ByteArray): Int {
        if (length < OVERHEAD || !isV2(block, length)) {
            throw IllegalStateException("Not a format 2 ($MAGIC) block")
        }
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(
            Cipher.DECRYPT_MODE, SecretKeySpec(encKey, "AES"),
            GCMParameterSpec(TAG_SIZE * 8, block, 7, NONCE_SIZE)
        )
        cipher.updateAAD(aad(index))
        try {
            return cipher.doFinal(block, 7 + NONCE_SIZE, length - 7 - NONCE_SIZE, output, 0)
        } catch (e: AEADBadTagException) {
            throw IllegalStateException(
                "Block $index failed authentication: it was changed, moved, or encrypted with another key.", e
            )
        }
    }
}
