package com.vaultsync.launcher

import java.io.InputStream
import java.nio.ByteBuffer
import java.nio.channels.FileChannel
import java.security.MessageDigest
import javax.crypto.spec.SecretKeySpec

/**
 * Reads from [input] until [length] bytes are in [buffer] or the stream ends.
 *
 * InputStream.read may return fewer bytes than asked for before the end of the
 * stream: pipes do (64 KB at a time), and so do content providers that serve a
 * document through one. Code that treats each read() as one sync block would
 * then cut the file at the wrong offsets, and every later block hash (and every
 * block saved for a local version) would describe the wrong bytes.
 *
 * Returns the number of bytes read, which is less than [length] only at the end
 * of the stream, or -1 if the stream was already at its end.
 */
internal fun readBlock(input: InputStream, buffer: ByteArray, length: Int = buffer.size): Int {
    var total = 0
    while (total < length) {
        val read = input.read(buffer, total, length - total)
        if (read == -1) break
        total += read
    }
    return if (total == 0 && length > 0) -1 else total
}

/**
 * Splits [stream] into sync blocks (256 KB, or 1 MB from 10 MB on: the same
 * layout the upload and the server use) and returns each block's hash: the
 * SHA-256 of the encrypted block (in block [format]) when [secretKey] is given,
 * else of the plain block. When [fileDigest] is given, every plaintext byte is
 * also fed into it.
 */
internal fun hashStreamBlocks(
    stream: InputStream,
    secretKey: SecretKeySpec?,
    fileSize: Long,
    cryptoEngine: CryptoEngine,
    fileDigest: MessageDigest? = null,
    format: Int = 1
): List<String> {
    val buffer = ByteArray(CryptoEngine.getBlockSize(fileSize))
    val encryptedBuffer = ByteArray(CryptoEngine.getEncryptedBlockSize(fileSize, format))
    val hashes = mutableListOf<String>()
    while (true) {
        val read = readBlock(stream, buffer)
        if (read == -1) break
        fileDigest?.update(buffer, 0, read)
        if (secretKey != null) {
            val encryptedLength = cryptoEngine.encryptBlock(buffer, read, secretKey, encryptedBuffer, hashes.size, format)
            hashes.add(cryptoEngine.calculateHash(encryptedBuffer, encryptedLength))
        } else {
            hashes.add(cryptoEngine.calculateHash(buffer, read))
        }
        if (read < buffer.size) break // a short block only comes at the end
    }
    return hashes
}

/**
 * Decrypts an encrypted stream into [output]. [format] is the stored blob's block
 * format, from the server's `x-vaultsync-format` header: 1 (NEOSYNC: magic + IV +
 * AES-CBC ciphertext) or 2 (NEOSYN2, see BlockCipherV2). It sets the block size
 * the stream is split by.
 * The final block is almost always a partial block (smaller than [expectedBlockSize]),
 * and MUST be flushed after the stream ends — that is what this function guarantees.
 *
 * Extracted from DownloadManager so it can be tested with plain JUnit (no Android deps).
 */
internal fun decryptEncryptedStream(
    inputStream: InputStream,
    output: FileChannel,
    secretKey: SecretKeySpec,
    cryptoEngine: CryptoEngine,
    patchIndices: List<Int>?,
    fileSize: Long,
    format: Int = 1
) {
    val plainBlockSize = CryptoEngine.getBlockSize(fileSize)
    val expectedBlockSize = CryptoEngine.getEncryptedBlockSize(fileSize, format)

    val ringBuffer = ByteBuffer.allocate(expectedBlockSize * 2)
    val block = ByteArray(expectedBlockSize)
    val decryptedBuffer = ByteArray(expectedBlockSize + 32)
    var currentIdx = 0

    val chunk = ByteArray(65536)
    while (true) {
        val readCount = inputStream.read(chunk)
        if (readCount == -1) break

        ringBuffer.put(chunk, 0, readCount)
        ringBuffer.flip()
        while (ringBuffer.remaining() >= expectedBlockSize) {
            ringBuffer.get(block, 0, expectedBlockSize)
            val blockIndex = if (patchIndices != null) patchIndices[currentIdx].toLong() else currentIdx.toLong()
            val decryptedLength = cryptoEngine.decryptBlock(block, expectedBlockSize, secretKey, decryptedBuffer, blockIndex.toInt())
            output.position(blockIndex * plainBlockSize)
            output.write(ByteBuffer.wrap(decryptedBuffer, 0, decryptedLength))
            currentIdx++
        }
        ringBuffer.compact()
    }

    // Flush the final partial block — this is the fix for the Eden save corruption bug.
    // The main loop only fires when a full expectedBlockSize chunk is available.
    // The last block is almost always smaller; without this flush it would be silently dropped.
    ringBuffer.flip()
    if (ringBuffer.hasRemaining() && (patchIndices == null || currentIdx < patchIndices.size)) {
        val remaining = ringBuffer.remaining()
        val lastBlock = ByteArray(remaining)
        ringBuffer.get(lastBlock, 0, remaining)
        val blockIndex = if (patchIndices != null) patchIndices[currentIdx].toLong() else currentIdx.toLong()
        val decryptedLength = cryptoEngine.decryptBlock(lastBlock, remaining, secretKey, decryptedBuffer, blockIndex.toInt())
        output.position(blockIndex * plainBlockSize)
        output.write(ByteBuffer.wrap(decryptedBuffer, 0, decryptedLength))
        currentIdx++
    }

    // Validate all requested patch blocks were received. An early EOF from the server
    // means some blocks were never written; marking the file as synced in that state
    // would leave it silently corrupt.
    if (patchIndices != null && currentIdx < patchIndices.size) {
        throw java.io.EOFException(
            "Incomplete patch download: received $currentIdx of ${patchIndices.size} blocks"
        )
    }
}
