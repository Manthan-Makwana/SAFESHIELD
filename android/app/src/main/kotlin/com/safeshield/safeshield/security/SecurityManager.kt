package com.safeshield.safeshield.security

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import androidx.fragment.app.FragmentActivity
import java.nio.charset.StandardCharsets
import java.security.KeyStore
import java.security.MessageDigest
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec

/**
 * Manages Strict Mode PIN hashing (PBKDF2WithHmacSHA256 + per-user random salt),
 * Android Keystore AES-256-GCM sealing of sensitive security records, and BiometricPrompt.
 */
class SecurityManager(private val context: Context) {

    private val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    private val random = SecureRandom()

    fun hasPin(): Boolean = prefs.contains(KEY_PIN_HASH_ENC) && prefs.contains(KEY_PIN_SALT)

    fun setPin(pin: String, trustedContactHint: String?): Boolean {
        if (pin.length !in 4..12 || !pin.all { it.isDigit() }) {
            return false
        }
        val salt = ByteArray(16).also { random.nextBytes(it) }
        val hash = derivePinHash(pin, salt)
        val sealedHash = encryptWithKeystore(hash)

        val editor = prefs.edit()
            .putString(KEY_PIN_SALT, Base64.encodeToString(salt, Base64.NO_WRAP))
            .putString(KEY_PIN_HASH_ENC, sealedHash)

        if (!trustedContactHint.isNullOrBlank()) {
            val sealedHint = encryptWithKeystore(trustedContactHint.trim().toByteArray(StandardCharsets.UTF_8))
            editor.putString(KEY_TRUSTED_HINT_ENC, sealedHint)
        } else {
            editor.remove(KEY_TRUSTED_HINT_ENC)
        }
        return editor.commit()
    }

    fun verifyPin(pin: String): Boolean {
        val saltB64 = prefs.getString(KEY_PIN_SALT, null) ?: return false
        val sealedHash = prefs.getString(KEY_PIN_HASH_ENC, null) ?: return false
        return try {
            val salt = Base64.decode(saltB64, Base64.NO_WRAP)
            val expectedHash = decryptWithKeystore(sealedHash) ?: return false
            val candidateHash = derivePinHash(pin, salt)
            MessageDigest.isEqual(expectedHash, candidateHash)
        } catch (_: Exception) {
            false
        }
    }

    fun clearPin(currentPin: String): Boolean {
        if (!verifyPin(currentPin)) return false
        prefs.edit()
            .remove(KEY_PIN_SALT)
            .remove(KEY_PIN_HASH_ENC)
            .remove(KEY_TRUSTED_HINT_ENC)
            .apply()
        return true
    }

    fun forceClearPinForRecovery() {
        prefs.edit()
            .remove(KEY_PIN_SALT)
            .remove(KEY_PIN_HASH_ENC)
            .remove(KEY_TRUSTED_HINT_ENC)
            .apply()
    }

    fun getTrustedContactHint(): String? {
        val enc = prefs.getString(KEY_TRUSTED_HINT_ENC, null) ?: return null
        return try {
            decryptWithKeystore(enc)?.toString(StandardCharsets.UTF_8)
        } catch (_: Exception) {
            null
        }
    }

    fun canUseBiometrics(): Boolean {
        val manager = BiometricManager.from(context)
        val result = manager.canAuthenticate(
            BiometricManager.Authenticators.BIOMETRIC_STRONG or
                BiometricManager.Authenticators.BIOMETRIC_WEAK
        )
        return result == BiometricManager.BIOMETRIC_SUCCESS
    }

    fun authenticateBiometrics(
        activity: FragmentActivity,
        title: String,
        subtitle: String,
        negativeButtonText: String,
        onResult: (Boolean, String?) -> Unit
    ) {
        if (!canUseBiometrics()) {
            onResult(false, "Biometric authentication is not available on this device.")
            return
        }
        val executor = ContextCompat.getMainExecutor(activity)
        val prompt = BiometricPrompt(
            activity,
            executor,
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                    onResult(true, null)
                }

                override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                    onResult(false, errString.toString())
                }

                override fun onAuthenticationFailed() {
                    // System keeps prompt open for retry
                }
            }
        )

        val promptInfo = BiometricPrompt.PromptInfo.Builder()
            .setTitle(title)
            .setSubtitle(subtitle)
            .setNegativeButtonText(negativeButtonText)
            .setAllowedAuthenticators(
                BiometricManager.Authenticators.BIOMETRIC_STRONG or
                    BiometricManager.Authenticators.BIOMETRIC_WEAK
            )
            .build()

        prompt.authenticate(promptInfo)
    }

    private fun derivePinHash(pin: String, salt: ByteArray): ByteArray {
        val spec = PBEKeySpec(pin.toCharArray(), salt, PBKDF2_ITERATIONS, 256)
        return try {
            SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
        } finally {
            spec.clearPassword()
        }
    }

    private fun getOrCreateKeystoreKey(): SecretKey {
        val keyStore = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
        val existing = keyStore.getKey(KEY_ALIAS, null) as? SecretKey
        if (existing != null) return existing

        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, ANDROID_KEYSTORE)
        val spec = KeyGenParameterSpec.Builder(
            KEY_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .build()
        generator.init(spec)
        return generator.generateKey()
    }

    private fun encryptWithKeystore(plaintext: ByteArray): String {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, getOrCreateKeystoreKey())
        val iv = cipher.iv
        val ciphertext = cipher.doFinal(plaintext)
        val combined = ByteArray(1 + iv.size + ciphertext.size)
        combined[0] = iv.size.toByte()
        System.arraycopy(iv, 0, combined, 1, iv.size)
        System.arraycopy(ciphertext, 0, combined, 1 + iv.size, ciphertext.size)
        return Base64.encodeToString(combined, Base64.NO_WRAP)
    }

    private fun decryptWithKeystore(encoded: String): ByteArray? {
        val combined = Base64.decode(encoded, Base64.NO_WRAP)
        if (combined.size < 2) return null
        val ivLen = combined[0].toInt() and 0xFF
        if (combined.size <= 1 + ivLen) return null
        val iv = combined.copyOfRange(1, 1 + ivLen)
        val ciphertext = combined.copyOfRange(1 + ivLen, combined.size)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, getOrCreateKeystoreKey(), GCMParameterSpec(128, iv))
        return cipher.doFinal(ciphertext)
    }

    companion object {
        private const val PREFS_NAME = "safeshield_security_prefs"
        private const val KEY_ALIAS = "safeshield_strict_pin_aes_key"
        private const val ANDROID_KEYSTORE = "AndroidKeyStore"
        private const val KEY_PIN_SALT = "pin_salt"
        private const val KEY_PIN_HASH_ENC = "pin_hash_enc"
        private const val KEY_TRUSTED_HINT_ENC = "trusted_hint_enc"
        private const val PBKDF2_ITERATIONS = 120_000
    }
}
