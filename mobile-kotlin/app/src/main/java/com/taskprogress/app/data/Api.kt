package com.taskprogress.app.data

import android.os.Handler
import android.os.Looper
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.SocketTimeoutException
import java.net.URL
import java.net.URLEncoder
import java.util.concurrent.Executors

/** Erreur renvoyée par l'API (ou problème réseau) avec un message lisible. */
class ApiException(
    message: String,
    val statusCode: Int = 0,
    val fieldErrors: Map<String, String> = emptyMap(),
) : Exception(message)

/**
 * Accès à l'API REST PHP (HTTP + JSON, jeton Bearer).
 * Les appels réseau sont faits dans un thread séparé ; le résultat revient sur le thread principal.
 */
object Api {
    private val executor = Executors.newFixedThreadPool(3)
    private val mainThread = Handler(Looper.getMainLooper())

    /** Exécute [task] en arrière-plan, puis [onSuccess] ou [onError] sur le thread de l'interface. */
    fun <T> run(task: () -> T, onSuccess: (T) -> Unit, onError: (ApiException) -> Unit) {
        executor.execute {
            try {
                val result = task()
                mainThread.post { onSuccess(result) }
            } catch (e: ApiException) {
                mainThread.post { onError(e) }
            } catch (e: Exception) {
                mainThread.post { onError(ApiException("Erreur inattendue : ${e.message}")) }
            }
        }
    }

    // ------------------------------------------------------------------ HTTP

    private fun open(method: String, path: String, query: Map<String, String?> = emptyMap()): HttpURLConnection {
        val params = query.filterValues { !it.isNullOrEmpty() }
            .map { "${URLEncoder.encode(it.key, "UTF-8")}=${URLEncoder.encode(it.value, "UTF-8")}" }
            .joinToString("&")
        val url = URL(Session.apiUrl + path + if (params.isEmpty()) "" else "?$params")
        val connection = url.openConnection() as HttpURLConnection
        connection.requestMethod = method
        connection.connectTimeout = 10_000
        connection.readTimeout = 20_000
        connection.setRequestProperty("Accept", "application/json")
        Session.token?.let { connection.setRequestProperty("Authorization", "Bearer $it") }
        return connection
    }

    private fun send(method: String, path: String, body: JSONObject? = null, query: Map<String, String?> = emptyMap()): JSONObject {
        val connection = open(method, path, query)
        try {
            if (body != null) {
                connection.doOutput = true
                connection.setRequestProperty("Content-Type", "application/json; charset=utf-8")
                connection.outputStream.use { it.write(body.toString().toByteArray(Charsets.UTF_8)) }
            }
            return readJson(connection)
        } catch (e: SocketTimeoutException) {
            throw ApiException("Le serveur ne répond pas. Réessayez dans un instant.")
        } catch (e: IOException) {
            throw ApiException("Impossible de joindre le serveur. Vérifiez votre connexion et l'adresse du serveur.")
        } finally {
            connection.disconnect()
        }
    }

    private fun readJson(connection: HttpURLConnection): JSONObject {
        val code = connection.responseCode
        val stream = if (code in 200..299) connection.inputStream else connection.errorStream
        val text = stream?.bufferedReader()?.use { it.readText() } ?: ""
        val json = try {
            JSONObject(text)
        } catch (e: JSONException) {
            if (code in 200..299) throw ApiException("Réponse du serveur illisible.", code)
            JSONObject()
        }
        if (code in 200..299) return json
        val errors = mutableMapOf<String, String>()
        json.optJSONObject("errors")?.let { e -> e.keys().forEach { key -> errors[key] = e.getString(key) } }
        throw ApiException(json.optString("error", "Erreur du serveur ($code)."), code, errors)
    }

    private fun get(path: String, query: Map<String, String?> = emptyMap()) = send("GET", path, null, query)
    private fun post(path: String, body: JSONObject = JSONObject()) = send("POST", path, body)
    private fun put(path: String, body: JSONObject) = send("PUT", path, body)
    private fun delete(path: String) = send("DELETE", path)

    // ------------------------------------------------------- Authentification

    fun health(baseUrl: String): Boolean = try {
        val connection = URL("$baseUrl/health").openConnection() as HttpURLConnection
        connection.connectTimeout = 8_000
        connection.readTimeout = 8_000
        val ok = connection.responseCode == 200 && connection.inputStream.bufferedReader().readText().contains("\"ok\"")
        connection.disconnect()
        ok
    } catch (e: Exception) {
        false
    }

    fun login(email: String, password: String): User {
        val data = post("/auth/login", JSONObject().put("email", email).put("password", password))
        Session.save(data.getString("token"), data.getJSONObject("user"))
        return Session.user!!
    }

    fun me(): User {
        val userJson = get("/auth/me").getJSONObject("user")
        Session.updateUser(userJson)
        return Session.user!!
    }

    fun logout() {
        try {
            post("/auth/logout")
        } catch (e: ApiException) {
            // La session locale est supprimée même si le serveur est injoignable.
        }
        Session.clear()
    }

    fun changePassword(current: String, newPassword: String) {
        put("/auth/password", JSONObject().put("current_password", current).put("new_password", newPassword))
    }

    // ------------------------------------------------------- Tableau de bord

    fun dashboard(): JSONObject = get("/dashboard").getJSONObject("dashboard")

    fun activity(limit: Int): List<HistoryEntry> =
        get("/activity", mapOf("limit" to "$limit")).getJSONArray("activity").mapObjects(HistoryEntry::fromJson)

    // ------------------------------------------------------- Projets

    fun projects(status: String): List<Project> =
        get("/projects", mapOf("status" to status)).getJSONArray("projects").mapObjects(Project::fromJson)

    fun project(id: Int): Project = Project.fromJson(get("/projects/$id").getJSONObject("project"))

    fun createProject(body: JSONObject) = Project.fromJson(post("/projects", body).getJSONObject("project"))

    fun updateProject(id: Int, body: JSONObject) = Project.fromJson(put("/projects/$id", body).getJSONObject("project"))

    fun archiveProject(id: Int) { post("/projects/$id/archive") }

    fun deleteProject(id: Int) { delete("/projects/$id") }

    fun addMember(projectId: Int, userId: Int) { post("/projects/$projectId/members", JSONObject().put("user_id", userId)) }

    fun removeMember(projectId: Int, userId: Int) { delete("/projects/$projectId/members/$userId") }

    // ------------------------------------------------------- Tâches

    fun tasks(status: String?, overdue: Boolean, search: String?): List<Task> = get(
        "/tasks", mapOf("status" to status, "overdue" to if (overdue) "1" else null, "q" to search)
    ).getJSONArray("tasks").mapObjects(Task::fromJson)

    fun task(id: Int): Task = Task.fromJson(get("/tasks/$id").getJSONObject("task"))

    fun createTask(body: JSONObject) = Task.fromJson(post("/tasks", body).getJSONObject("task"))

    fun updateTask(id: Int, body: JSONObject) = Task.fromJson(put("/tasks/$id", body).getJSONObject("task"))

    fun updateProgress(id: Int, status: String?, progress: Int?, comment: String): Task {
        val body = JSONObject()
        if (status != null) body.put("status", status)
        if (progress != null) body.put("progress", progress)
        if (comment.isNotBlank()) body.put("comment", comment.trim())
        return Task.fromJson(put("/tasks/$id/progress", body).getJSONObject("task"))
    }

    fun deleteTask(id: Int) { delete("/tasks/$id") }

    fun addComment(taskId: Int, body: String) { post("/tasks/$taskId/comments", JSONObject().put("body", body)) }

    // ------------------------------------------------------- Livrables

    /** Envoi du fichier en multipart/form-data (champs « file » et « note »). */
    fun uploadDeliverable(taskId: Int, bytes: ByteArray, fileName: String, note: String): Deliverable {
        val boundary = "----TaskProgress${System.currentTimeMillis()}"
        val connection = open("POST", "/tasks/$taskId/deliverables")
        try {
            connection.doOutput = true
            connection.setRequestProperty("Content-Type", "multipart/form-data; boundary=$boundary")
            connection.outputStream.use { out ->
                fun text(s: String) = out.write(s.toByteArray(Charsets.UTF_8))
                text("--$boundary\r\nContent-Disposition: form-data; name=\"note\"\r\n\r\n$note\r\n")
                text("--$boundary\r\nContent-Disposition: form-data; name=\"file\"; filename=\"${fileName.replace("\"", "")}\"\r\n")
                text("Content-Type: application/octet-stream\r\n\r\n")
                out.write(bytes)
                text("\r\n--$boundary--\r\n")
            }
            return Deliverable.fromJson(readJson(connection).getJSONObject("deliverable"))
        } catch (e: IOException) {
            throw ApiException("Envoi du fichier impossible. Vérifiez la connexion au serveur.")
        } finally {
            connection.disconnect()
        }
    }

    fun deliverables(status: String): List<Deliverable> =
        get("/deliverables", mapOf("status" to status)).getJSONArray("deliverables").mapObjects(Deliverable::fromJson)

    fun deliverable(id: Int) = Deliverable.fromJson(get("/deliverables/$id").getJSONObject("deliverable"))

    fun reviewDeliverable(id: Int, decision: String, comment: String) {
        post("/deliverables/$id/review", JSONObject().put("decision", decision).put("comment", comment))
    }

    /** Télécharge le fichier (contrôle d'accès côté serveur) dans [folder] et retourne le fichier local. */
    fun downloadDeliverable(deliverable: Deliverable, folder: File): File {
        val connection = open("GET", "/deliverables/${deliverable.id}/download")
        try {
            if (connection.responseCode != 200) readJson(connection)
            folder.mkdirs()
            val safeName = deliverable.originalName.replace(Regex("[^\\w.\\-]"), "_")
            val file = File(folder, "livrable_${deliverable.id}_$safeName")
            connection.inputStream.use { input -> file.outputStream().use { input.copyTo(it) } }
            return file
        } catch (e: IOException) {
            throw ApiException("Téléchargement impossible. Vérifiez la connexion au serveur.")
        } finally {
            connection.disconnect()
        }
    }

    // ------------------------------------------------------- Notifications

    fun notifications(): Pair<List<AppNotification>, Int> {
        val data = get("/notifications")
        return data.getJSONArray("notifications").mapObjects(AppNotification::fromJson) to data.getInt("unread")
    }

    fun unreadCount(): Int = get("/notifications/unread-count").getInt("unread")

    fun markRead(id: Int) { post("/notifications/$id/read") }

    fun markAllRead() { post("/notifications/read-all") }

    // ------------------------------------------------------- Comptes et rôles

    fun users(role: String?, status: String?, search: String?): List<User> =
        get("/users", mapOf("role" to role, "status" to status, "q" to search)).getJSONArray("users").mapObjects(User::fromJson)

    /** Fiche complète : utilisateur + projets + charge de travail. */
    fun userDetails(id: Int): JSONObject = get("/users/$id").getJSONObject("user")

    fun createUser(body: JSONObject) { post("/users", body) }

    fun updateUser(id: Int, body: JSONObject) { put("/users/$id", body) }

    fun roles(): List<Role> = get("/roles").getJSONArray("roles").mapObjects(Role::fromJson)
}

/** Raccourci : liste d'objets JSON → liste Kotlin. */
fun JSONArray.objects(): List<JSONObject> = (0 until length()).map { getJSONObject(it) }
