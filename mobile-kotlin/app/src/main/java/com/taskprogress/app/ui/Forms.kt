package com.taskprogress.app.ui

import android.app.DatePickerDialog
import android.content.Context
import android.widget.ArrayAdapter
import android.widget.AutoCompleteTextView
import com.google.android.material.textfield.TextInputEditText
import com.google.android.material.textfield.TextInputLayout
import java.time.LocalDate

// Aides pour les formulaires : sélection de date, listes déroulantes, erreurs du serveur.

/**
 * Champ de date non saisissable : un appui ouvre le calendrier, la date choisie s'affiche en JJ/MM/AAAA.
 * [getValue] retourne la date courante et [onPicked] reçoit la nouvelle date.
 */
fun TextInputEditText.asDateField(getValue: () -> LocalDate?, onPicked: (LocalDate) -> Unit) {
    isFocusable = false
    isClickable = true
    setText(getValue()?.let { formatDate(it) } ?: "")
    setOnClickListener {
        val initial = getValue() ?: LocalDate.now()
        DatePickerDialog(context, { _, year, month, day ->
            val date = LocalDate.of(year, month + 1, day)
            setText(formatDate(date))
            onPicked(date)
        }, initial.year, initial.monthValue - 1, initial.dayOfMonth).show()
    }
}

/** Liste déroulante (style « exposed dropdown ») : affiche les libellés, retourne l'index choisi. */
fun AutoCompleteTextView.setOptions(context: Context, labels: List<String>, selectedIndex: Int, onSelect: (Int) -> Unit) {
    setAdapter(ArrayAdapter(context, android.R.layout.simple_list_item_1, labels))
    if (selectedIndex in labels.indices) setText(labels[selectedIndex], false)
    setOnItemClickListener { _, _, position, _ -> onSelect(position) }
}

/** Affiche sous chaque champ l'erreur renvoyée par l'API pour ce nom de champ. */
fun showFieldErrors(errors: Map<String, String>, fields: Map<String, TextInputLayout>) {
    fields.forEach { (key, layout) -> layout.error = errors[key] }
}

/** Règle commune des mots de passe (identique à celle du serveur). */
fun isStrongPassword(value: String) =
    value.length >= 8 && value.any { it.isLetter() } && value.any { it.isDigit() }
