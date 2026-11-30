package com.taskprogress.app.ui

import android.view.View
import android.view.inputmethod.EditorInfo
import android.widget.EditText
import android.widget.HorizontalScrollView
import android.widget.LinearLayout
import android.widget.ListView
import android.widget.TextView
import com.google.android.material.button.MaterialButton
import com.google.android.material.button.MaterialButtonToggleGroup
import androidx.core.content.ContextCompat
import com.google.android.material.chip.Chip
import com.google.android.material.chip.ChipGroup
import com.google.android.material.textfield.TextInputLayout
import com.taskprogress.app.R

/**
 * Base des écrans de liste (layout activity_list) : filtres, recherche,
 * affichage de la liste ou d'un message quand elle est vide.
 */
abstract class ListScreen : BaseActivity() {

    protected val list: ListView get() = findViewById(R.id.list)
    protected val header: LinearLayout get() = findViewById(R.id.list_header)

    protected fun showTabBar(selectedId: Int) {
        findViewById<View>(R.id.bottom_nav_container).visibility = View.VISIBLE
        setupBottomNav(selectedId)
    }

    /** Affiche la liste, ou le message « liste vide » si elle ne contient rien. */
    protected fun showList(count: Int, emptyTitle: String, emptyMessage: String = "") {
        showContent()
        findViewById<View>(R.id.empty).visibility = if (count == 0) View.VISIBLE else View.GONE
        findViewById<TextView>(R.id.empty_title).text = emptyTitle
        findViewById<TextView>(R.id.empty_message).text = emptyMessage
    }

    /** Sélecteur à deux ou trois segments (ex. « En cours » / « Archivés »). */
    protected fun addSegments(options: List<Pair<String, String>>, selected: String, onChange: (String) -> Unit) {
        val group = MaterialButtonToggleGroup(this).apply {
            isSingleSelection = true
            isSelectionRequired = true
            layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply {
                setMargins(dp(16), dp(12), dp(16), 0)
            }
        }
        options.forEach { (key, label) ->
            val button = MaterialButton(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle).apply {
                id = View.generateViewId()
                text = label
                tag = key
                layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
                backgroundTintList = ContextCompat.getColorStateList(context, R.color.selection_bg)
                setTextColor(ContextCompat.getColorStateList(context, R.color.selection_text))
                strokeColor = ContextCompat.getColorStateList(context, R.color.line)
                cornerRadius = dp(22)
            }
            group.addView(button)
            if (key == selected) group.check(button.id)
        }
        group.addOnButtonCheckedListener { g, checkedId, isChecked ->
            if (isChecked) onChange(g.findViewById<View>(checkedId).tag as String)
        }
        header.addView(group)
    }

    /** Filtres défilants à choix unique (statuts, rôles…). */
    protected fun addChips(options: List<Pair<String, String>>, selected: String, onChange: (String) -> Unit) {
        val group = ChipGroup(this).apply {
            isSingleSelection = true
            isSelectionRequired = true
            isSingleLine = true
        }
        options.forEach { (key, label) ->
            val chip = Chip(this, null, com.google.android.material.R.attr.chipStyle).apply {
                id = View.generateViewId()
                text = label
                tag = key
                isCheckable = true
                isCheckedIconVisible = false
                shapeAppearanceModel = shapeAppearanceModel.withCornerSize(dp(18).toFloat())
                chipBackgroundColor = ContextCompat.getColorStateList(context, R.color.selection_bg)
                setTextColor(ContextCompat.getColorStateList(context, R.color.selection_text))
                chipStrokeColor = ContextCompat.getColorStateList(context, R.color.line)
                chipStrokeWidth = dp(1).toFloat()
                setEnsureMinTouchTargetSize(false)
            }
            group.addView(chip)
            if (key == selected) chip.isChecked = true
        }
        group.setOnCheckedStateChangeListener { g, ids ->
            ids.firstOrNull()?.let { onChange(g.findViewById<View>(it).tag as String) }
        }
        header.addView(HorizontalScrollView(this).apply {
            isHorizontalScrollBarEnabled = false
            setPadding(dp(16), dp(4), dp(16), 0)
            clipToPadding = false
            addView(group)
        })
    }

    /** Champ de recherche : la recherche est lancée avec la touche « Rechercher » du clavier. */
    protected fun addSearch(hint: String, onSearch: (String) -> Unit) {
        val layout = TextInputLayout(this, null, com.google.android.material.R.attr.textInputStyle).apply {
            this.hint = hint
            startIconDrawable = getDrawable(R.drawable.ic_search)
            layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply {
                setMargins(dp(16), dp(12), dp(16), 0)
            }
        }
        val field = com.google.android.material.textfield.TextInputEditText(layout.context).apply {
            imeOptions = EditorInfo.IME_ACTION_SEARCH
            setSingleLine()
        }
        layout.addView(field)
        field.setOnEditorActionListener { v, actionId, _ ->
            if (actionId == EditorInfo.IME_ACTION_SEARCH) {
                onSearch((v as EditText).text.toString().trim())
                true
            } else false
        }
        header.addView(layout)
    }
}
