package com.taskprogress.app.data

import org.json.JSONArray
import org.json.JSONObject
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.format.DateTimeFormatter

// Lecture tolérante des réponses JSON de l'API (les valeurs null deviennent "" ou null).

private val DATE_TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss")

fun JSONObject.str(key: String): String = if (isNull(key)) "" else optString(key, "")

fun JSONObject.int(key: String): Int = if (isNull(key)) 0 else optInt(key, 0)

fun JSONObject.intOrNull(key: String): Int? = if (isNull(key)) null else optInt(key)

fun JSONObject.bool(key: String): Boolean = !isNull(key) && (optInt(key, 0) == 1 || optBoolean(key, false))

fun JSONObject.date(key: String): LocalDate? =
    if (isNull(key)) null else runCatching { LocalDate.parse(optString(key).take(10)) }.getOrNull()

fun JSONObject.dateTime(key: String): LocalDateTime? =
    if (isNull(key)) null else runCatching { LocalDateTime.parse(optString(key), DATE_TIME) }.getOrNull()

/** Transforme un tableau JSON en liste d'objets avec la fonction de conversion donnée. */
fun <T> JSONArray?.mapObjects(convert: (JSONObject) -> T): List<T> {
    if (this == null) return emptyList()
    return (0 until length()).map { convert(getJSONObject(it)) }
}
