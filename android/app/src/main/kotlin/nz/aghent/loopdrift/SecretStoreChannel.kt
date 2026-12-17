package nz.aghent.loopdrift

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class SecretStoreChannel(
    context: Context,
    messenger: BinaryMessenger,
) {
    private val appContext = context.applicationContext
    private val prefs = appContext.getSharedPreferences(
        "loopdrift_secrets",
        Context.MODE_PRIVATE,
    )
    private val main = Handler(Looper.getMainLooper())
    private val channel = MethodChannel(
        messenger,
        "nz.aghent.loopdrift/secret_store",
    )

    init {
        channel.setMethodCallHandler { call, result ->
            Thread {
                try {
                    val value = when (call.method) {
                        "write" -> {
                            write(call)
                            null
                        }
                        "read" -> read(call)
                        "delete" -> {
                            delete(call)
                            null
                        }
                        else -> {
                            main.post { result.notImplemented() }
                            return@Thread
                        }
                    }
                    main.post { result.success(value) }
                } catch (error: Exception) {
                    main.post {
                        result.error("secret_store_failed", error.message, null)
                    }
                }
            }.start()
        }
    }

    private fun write(call: MethodCall) {
        val key = stringArg(call, "key")
        val value = stringArg(call, "value")
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, secretKey())
        val encrypted = cipher.doFinal(value.toByteArray(Charsets.UTF_8))
        val payload = ByteArray(cipher.iv.size + encrypted.size)
        System.arraycopy(cipher.iv, 0, payload, 0, cipher.iv.size)
        System.arraycopy(
            encrypted,
            0,
            payload,
            cipher.iv.size,
            encrypted.size,
        )
        if (!prefs.edit()
                .putString(key, Base64.encodeToString(payload, Base64.NO_WRAP))
                .commit()
        ) {
            throw IllegalStateException("Cannot persist secret")
        }
    }

    private fun read(call: MethodCall): String? {
        val key = stringArg(call, "key")
        val stored = prefs.getString(key, null) ?: return null
        return try {
            val payload = Base64.decode(stored, Base64.NO_WRAP)
            if (payload.size <= 12) return null
            val iv = payload.copyOfRange(0, 12)
            val encrypted = payload.copyOfRange(12, payload.size)
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(
                Cipher.DECRYPT_MODE,
                secretKey(),
                GCMParameterSpec(128, iv),
            )
            String(cipher.doFinal(encrypted), Charsets.UTF_8)
        } catch (_: Exception) {
            prefs.edit().remove(key).commit()
            null
        }
    }

    private fun delete(call: MethodCall) {
        if (!prefs.edit().remove(stringArg(call, "key")).commit()) {
            throw IllegalStateException("Cannot delete secret")
        }
    }

    private fun stringArg(call: MethodCall, name: String): String {
        return call.argument<String>(name)
            ?: throw IllegalArgumentException("Missing $name")
    }

    @Synchronized
    private fun secretKey(): SecretKey {
        val keyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = keyStore.getEntry(
            "loopdrift_secret_store",
            null,
        ) as? KeyStore.SecretKeyEntry
        if (existing != null) return existing.secretKey

        val generator = KeyGenerator.getInstance(
            KeyProperties.KEY_ALGORITHM_AES,
            "AndroidKeyStore",
        )
        val spec = KeyGenParameterSpec.Builder(
            "loopdrift_secret_store",
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .build()
        generator.init(spec)
        return generator.generateKey()
    }
}
