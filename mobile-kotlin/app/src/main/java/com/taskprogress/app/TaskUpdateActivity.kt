package com.taskprogress.app

import android.os.Bundle
import android.view.View
import android.widget.Button
import android.widget.RadioButton
import android.widget.RadioGroup
import android.widget.SeekBar
import android.widget.TextView
import com.google.android.material.textfield.TextInputEditText
import com.taskprogress.app.data.Api
import com.taskprogress.app.data.Task
import com.taskprogress.app.ui.BaseActivity
import com.taskprogress.app.ui.TASK_STATUSES
import com.taskprogress.app.ui.statusLabel

/**
 * Mise à jour du statut, de l'avancement et ajout d'un commentaire.
 * L'employé ne peut choisir que « À faire » ou « En cours » : « Terminée » dépend de la validation du manager.
 */
class TaskUpdateActivity : BaseActivity() {

    private val selectedTaskId by lazy { intent.getIntExtra("taskId", 0) }
    private lateinit var task: Task
    private var selectedStatus: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_task_update)
        setupToolbar("Mettre à jour la tâche")
        findViewById<Button>(R.id.save).isEnabled = false
        call({ Api.task(selectedTaskId) }) { t ->
            task = t
            render()
        }
    }

    private fun render() {
        findViewById<TextView>(R.id.task_title).text = task.title
        val allowed = if (isManager) TASK_STATUSES else listOf("todo", "in_progress")
        findViewById<View>(R.id.status_hint).visibility = if (isManager) View.GONE else View.VISIBLE
        if (task.status !in allowed) {
            findViewById<TextView>(R.id.current_status).apply {
                visibility = View.VISIBLE
                text = "Statut actuel : ${statusLabel(task.status)}. Choisissez un nouveau statut pour reprendre la tâche."
            }
        }
        val group = findViewById<RadioGroup>(R.id.status_group)
        allowed.forEach { status ->
            val radio = RadioButton(this).apply {
                id = View.generateViewId()
                text = statusLabel(status)
                tag = status
                isChecked = status == task.status
            }
            group.addView(radio)
        }
        group.setOnCheckedChangeListener { g, checkedId -> selectedStatus = g.findViewById<View>(checkedId).tag as String }

        // La SeekBar va de 0 à 20 : chaque cran vaut 5 %.
        val seek = findViewById<SeekBar>(R.id.progress)
        val value = findViewById<TextView>(R.id.progress_value)
        seek.progress = task.progress / 5
        value.text = "${task.progress} %"
        seek.setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
            override fun onProgressChanged(bar: SeekBar, progress: Int, fromUser: Boolean) { value.text = "${progress * 5} %" }
            override fun onStartTrackingTouch(bar: SeekBar) {}
            override fun onStopTrackingTouch(bar: SeekBar) {}
        })
        seek.contentDescription = "Avancement"

        findViewById<Button>(R.id.save).apply {
            isEnabled = true
            setOnClickListener { save() }
        }
    }

    private fun save() {
        val progress = findViewById<SeekBar>(R.id.progress).progress * 5
        val comment = findViewById<TextInputEditText>(R.id.comment).text.toString()
        val status = selectedStatus?.takeIf { it != task.status }
        val newProgress = progress.takeIf { it != task.progress }
        if (status == null && newProgress == null && comment.isBlank()) {
            toast("Aucune modification à enregistrer.")
            return
        }
        val button = findViewById<Button>(R.id.save)
        button.isEnabled = false
        call({ Api.updateProgress(selectedTaskId, status, newProgress, comment) }, onError = { error ->
            button.isEnabled = true
            toast(error.message ?: "")
        }) {
            toast("Tâche mise à jour.")
            finish()
        }
    }
}
