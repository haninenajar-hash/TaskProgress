package com.taskprogress.app.data

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONObject

/**
 * Données conservées sur le téléphone avec SharedPreferences (comme le « Remember Me » du TP3) :
 * jeton de session, utilisateur connecté, adresse du serveur et e-mail mémorisé.
 */
object Session {
    /** 10.0.2.2 désigne l'ordinateur hôte depuis l'émulateur Android. */
    const val DEFAULT_API_URL = "http://10.0.2.2:8000/api"

    private lateinit var prefs: SharedPreferences

    var token: String? = null
        private set
    var user: User? = null
        private set
    var apiUrl: String = DEFAULT_API_URL
        private set

    /** À appeler au démarrage de chaque écran (sans effet si déjà chargé). */
    fun init(context: Context) {
        if (::prefs.isInitialized) return
        prefs = context.applicationContext.getSharedPreferences("TaskProgressPrefs", Context.MODE_PRIVATE)
        token = prefs.getString("TOKEN", null)
        apiUrl = prefs.getString("API_URL", DEFAULT_API_URL) ?: DEFAULT_API_URL
        user = prefs.getString("USER", null)?.let { User.fromJson(JSONObject(it)) }
    }

    fun save(newToken: String, userJson: JSONObject) {
        token = newToken
        user = User.fromJson(userJson)
        prefs.edit().putString("TOKEN", newToken).putString("USER", userJson.toString()).apply()
    }

    fun updateUser(userJson: JSONObject) {
        user = User.fromJson(userJson)
        prefs.edit().putString("USER", userJson.toString()).apply()
    }

    fun clear() {
        token = null
        user = null
        prefs.edit().remove("TOKEN").remove("USER").apply()
    }

    fun setApiUrl(url: String) {
        apiUrl = url
        prefs.edit().putString("API_URL", url).apply()
    }

    // « Se souvenir de moi » : seul l'e-mail est mémorisé, jamais le mot de passe.
    val rememberEmail: Boolean get() = prefs.getBoolean("REMEMBER", false)
    val rememberedEmail: String get() = prefs.getString("EMAIL", "") ?: ""

    fun setRememberedEmail(remember: Boolean, email: String) {
        val editor = prefs.edit()
        if (remember) editor.putBoolean("REMEMBER", true).putString("EMAIL", email)
        else editor.remove("REMEMBER").remove("EMAIL")
        editor.apply()
    }
}
