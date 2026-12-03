package com.vaultsync.launcher

import android.os.ParcelFileDescriptor
import java.io.File
import java.io.FileInputStream
import java.io.RandomAccessFile
import java.security.MessageDigest
import org.json.JSONArray
import org.json.JSONObject

class ShizukuService : IShizukuService.Stub() {

    override fun listFiles(path: String): List<String> {
        val dir = File(path)
        if (!dir.exists() || !dir.isDirectory) return emptyList()
        return dir.list()?.toList() ?: emptyList()
    }

    override fun listFileInfo(path: String): String {
        val dir = File(path)
        val results = JSONArray()
        if (!dir.exists() || !dir.isDirectory) return results.toString()
        
        dir.listFiles()?.forEach { file ->
            val obj = JSONObject()
            obj.put("name", file.name)
            obj.put("size", file.length())
            obj.put("lastModified", file.lastModified())
            obj.put("isDirectory", file.isDirectory)
            results.put(obj)
        }
        return results.toString()
    }

    override fun mkdirs(path: String): Boolean {
        return File(path).mkdirs()
    }

    override fun readFile(path: String, offset: Long, length: Int): ByteArray {
        val file = File(path)
        if (!file.exists()) return ByteArray(0)
        FileInputStream(file).use { input ->
            if (offset > 0) input.channel.position(offset)
            val buffer = ByteArray(length)
            val read = readBlock(input, buffer)
            return if (read == -1) {
                ByteArray(0)
            } else if (read == length) {
                buffer
            } else {
                buffer.sliceArray(0 until read)
            }
        }
    }

    override fun writeFile(path: String, data: ByteArray, offset: Long) {
        val file = File(path)
        val parent = file.parentFile
        if (parent != null && !parent.exists()) {
            parent.mkdirs()
        }
        RandomAccessFile(file, "rw").use { raf -> 
            raf.seek(offset)
            raf.write(data) 
        }
    }

    override fun setLastModified(path: String, time: Long): Boolean {
        val file = File(path)
        return if (file.exists()) {
            file.setLastModified(time)
        } else {
            false
        }
    }

    override fun renameFile(oldPath: String, newPath: String): Boolean {
        val oldFile = File(oldPath)
        val newFile = File(newPath)
        if (newFile.exists()) {
            newFile.delete()
        }
        return oldFile.renameTo(newFile)
    }

    override fun deleteFile(path: String): Boolean {
        val file = File(path)
        return if (file.exists()) {
            file.delete()
        } else {
            false
        }
    }

    override fun getFileSize(path: String): Long {
        val file = File(path)
        return if (file.exists()) {
            file.length()
        } else {
            -1L
        }
    }

    override fun getLastModified(path: String): Long {
        val file = File(path)
        return if (file.exists()) {
            file.lastModified()
        } else {
            0L
        }
    }

    override fun calculateHash(path: String): String {
        val file = File(path)
        if (!file.exists()) return ""
        val digest = MessageDigest.getInstance("SHA-256")
        FileInputStream(file).use { input ->
            val buffer = ByteArray(65536)
            var read: Int
            while (input.read(buffer).also { read = it } != -1) { 
                digest.update(buffer, 0, read) 
            }
        }
        return digest.digest().toHex()
    }

    override fun calculateBlockHashes(path: String, blockSize: Int): List<String> {
        val file = File(path)
        if (!file.exists()) return emptyList()
        val results = mutableListOf<String>()
        val digest = MessageDigest.getInstance("SHA-256")
        FileInputStream(file).use { input ->
            val buffer = ByteArray(blockSize)
            var read: Int
            while (readBlock(input, buffer).also { read = it } != -1) {
                digest.reset()
                digest.update(buffer, 0, read)
                results.add(digest.digest().toHex())
            }
        }
        return results
    }

    override fun openFile(path: String, mode: String): ParcelFileDescriptor? {
        val file = File(path)
        
        if (mode.contains("w")) {
            if (file.exists() && file.isDirectory) {
                return null
            }
            if (file.parentFile != null && !file.parentFile.exists()) {
                file.parentFile.mkdirs()
            }
        }
        val pfdMode = when (mode) {
            "r" -> ParcelFileDescriptor.MODE_READ_ONLY
            "w" -> ParcelFileDescriptor.MODE_WRITE_ONLY or ParcelFileDescriptor.MODE_CREATE
            "wt" -> ParcelFileDescriptor.MODE_WRITE_ONLY or ParcelFileDescriptor.MODE_CREATE or ParcelFileDescriptor.MODE_TRUNCATE
            "rw" -> ParcelFileDescriptor.MODE_READ_WRITE or ParcelFileDescriptor.MODE_CREATE
            "rwt" -> ParcelFileDescriptor.MODE_READ_WRITE or ParcelFileDescriptor.MODE_CREATE or ParcelFileDescriptor.MODE_TRUNCATE
            else -> ParcelFileDescriptor.MODE_READ_ONLY
        }
        return try { 
            ParcelFileDescriptor.open(file, pfdMode) 
        } catch (e: Exception) { 
            null 
        }
    }

    /**
     * Shizuku calls this (transaction 16777114) to stop the user service, e.g.
     * when the app process dies with daemon(false). The process runs as
     * `shell` with oom_score_adj -1000, so nothing else ever reclaims it: it
     * has to exit itself. While this was a no-op, the POCO F8 Pro had 11
     * orphaned `com.vaultsync.app:shizuku` processes at ~70 MB PSS each.
     */
    override fun destroy() {
        System.exit(0)
    }
}
