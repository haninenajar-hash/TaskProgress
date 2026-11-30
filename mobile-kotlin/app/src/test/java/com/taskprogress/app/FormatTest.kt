package com.taskprogress.app

import com.taskprogress.app.ui.deliverableStatusLabel
import com.taskprogress.app.ui.dueLabel
import com.taskprogress.app.ui.formatDate
import com.taskprogress.app.ui.formatDateTime
import com.taskprogress.app.ui.formatFileSize
import com.taskprogress.app.ui.isStrongPassword
import com.taskprogress.app.ui.statusLabel
import com.taskprogress.app.ui.timeAgo
import com.taskprogress.app.ui.toApiDate
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate
import java.time.LocalDateTime

/** Tests unitaires (JVM) des fonctions de mise en forme et de validation utilisées par les écrans. */
class FormatTest {

    @Test
    fun dates_auFormatFrancais() {
        assertEquals("05/03/2026", formatDate(LocalDate.of(2026, 3, 5)))
        assertEquals("—", formatDate(null))
        assertEquals("05/03/2026 à 14:07", formatDateTime(LocalDateTime.of(2026, 3, 5, 14, 7)))
        assertEquals("2026-12-15", toApiDate(LocalDate.of(2026, 12, 15)))
    }

    @Test
    fun echeances_relativesAAujourdhui() {
        val today = LocalDate.now()
        assertEquals("Aujourd'hui", dueLabel(today))
        assertEquals("Demain", dueLabel(today.plusDays(1)))
        assertEquals("Dans 15 j", dueLabel(today.plusDays(15)))
        assertEquals("En retard de 2 j", dueLabel(today.minusDays(2)))
        // Une tâche terminée affiche sa date, jamais un retard
        assertEquals(formatDate(today.minusDays(2)), dueLabel(today.minusDays(2), done = true))
    }

    @Test
    fun tempsEcoule() {
        val now = LocalDateTime.now()
        assertEquals("à l'instant", timeAgo(now))
        assertEquals("il y a 5 min", timeAgo(now.minusMinutes(5).minusSeconds(10)))
        assertEquals("il y a 3 h", timeAgo(now.minusHours(3).minusMinutes(1)))
        assertEquals("hier", timeAgo(now.minusDays(1).minusMinutes(1)))
    }

    @Test
    fun tailleDesFichiers() {
        assertEquals("665 o", formatFileSize(665))
        assertEquals("2 Ko", formatFileSize(2048))
        assertEquals("1,5 Mo", formatFileSize(1572864))
    }

    @Test
    fun libellesDesStatuts() {
        assertEquals("En validation", statusLabel("pending_review"))
        assertEquals("À corriger", statusLabel("to_fix"))
        assertEquals("Correction demandée", deliverableStatusLabel("correction_requested"))
    }

    @Test
    fun motDePasseRobuste() {
        assertTrue(isStrongPassword("Demo2026!"))
        assertFalse(isStrongPassword("court1"))
        assertFalse(isStrongPassword("sanschiffre"))
        assertFalse(isStrongPassword("12345678"))
    }
}
