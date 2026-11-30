package com.taskprogress.app

import android.content.Intent
import android.os.Bundle
import android.view.View
import android.widget.Button
import android.widget.LinearLayout
import android.widget.RadioButton
import android.widget.RadioGroup
import android.widget.TextView
import com.google.android.material.textfield.TextInputEditText
import com.google.android.material.textfield.TextInputLayout
import com.taskprogress.app.data.Api
import com.taskprogress.app.data.Deliverable
import com.taskprogress.app.ui.BaseActivity
import com.taskprogress.app.ui.DeliverableView
import com.taskprogress.app.ui.addInfo
import com.taskprogress.app.ui.addPanel
import com.taskprogress.app.ui.addSection
import com.taskprogress.app.ui.addText
import com.taskprogress.app.ui.dp
import com.taskprogress.app.ui.formatDateTime

/** Examen d'un livrable : ouverture du fichier puis décision commentée du manager. */
class DeliverableReviewActivity : BaseActivity() {

    private val deliverableId by lazy { intent.getIntExtra("deliverableId", 0) }
    private lateinit var content: LinearLayout
    private var decision = "approved"

    private val decisions = listOf(
        Triple("approved", "Valider le livrable", "La tâche passe à « Terminée »."),
        Triple("correction_requested", "Demander une correction", "L'employé doit déposer une nouvelle version."),
        Triple("rejected", "Refuser le livrable", "Le livrable ne convient pas ; la tâche repasse à corriger."),
    )

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_scroll)
        content = findViewById(R.id.content)
        setupToolbar("Examiner le livrable")
        load()
    }

    private fun load() {
        showLoading()
        call({ Api.deliverable(deliverableId) }, onError = { showError(it.message ?: "") { load() } }) {
            showContent()
            render(it)
        }
    }

    private fun render(d: Deliverable) {
        content.removeAllViews()
        val head = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(16), dp(16), 0)
        }
        head.addText(d.projectName.uppercase(), styleSmall = true)
        head.addText(d.taskTitle).apply { textSize = 16f; setTypeface(typeface, android.graphics.Typeface.BOLD) }
        head.addView(Button(this, null, androidx.appcompat.R.attr.borderlessButtonStyle).apply {
            text = "Voir la tâche"
            setOnClickListener {
                startActivity(Intent(this@DeliverableReviewActivity, TaskDetailActivity::class.java).putExtra("taskId", d.taskId))
            }
        })
        content.addView(head)

        content.addSection("Document")
        val doc = content.addPanel()
        doc.addView(DeliverableView.create(this, doc, d, null))
        doc.addView(com.taskprogress.app.ui.divider(this))
        doc.addInfo("Déposé par", d.uploadedByName)
        doc.addInfo("Déposé le", formatDateTime(d.submittedAt))
        doc.addView(Button(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle).apply {
            text = "Télécharger et ouvrir"
            setOnClickListener { DeliverableView.open(this@DeliverableReviewActivity, d) }
        }, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply {
            setMargins(dp(16), dp(8), dp(16), dp(16))
        })

        if (d.isPending && isManager) decisionForm() else content.addText("Ce livrable a déjà été traité.", styleSmall = true)
            .apply { setPadding(dp(16), dp(16), dp(16), 0) }
    }

    private fun decisionForm() {
        content.addSection("Décision")
        val panel = content.addPanel(padding = 8)
        val group = RadioGroup(this)
        decisions.forEach { (key, label, hint) ->
            group.addView(RadioButton(this).apply {
                id = View.generateViewId()
                text = "$label\n$hint"
                tag = key
                isChecked = key == decision
                setPadding(dp(8), dp(8), 0, dp(8))
            })
        }
        panel.addView(group)

        val commentLayout = layoutInflater.inflate(R.layout.view_review_comment, content, false) as TextInputLayout
        content.addView(commentLayout)
        val comment = commentLayout.findViewById<TextInputEditText>(R.id.review_comment_input)
        group.setOnCheckedChangeListener { g, id ->
            decision = g.findViewById<View>(id).tag as String
            commentLayout.hint = if (decision == "approved") "Commentaire (facultatif)" else "Commentaire *"
            commentLayout.error = null
        }

        val submit = com.google.android.material.button.MaterialButton(this).apply { text = "Enregistrer la décision" }
        content.addView(submit, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply {
            setMargins(dp(16), dp(16), dp(16), 0)
        })
        submit.setOnClickListener {
            val text = comment.text.toString().trim()
            if (decision != "approved" && text.isEmpty()) {
                commentLayout.error = "Expliquez à l'employé ce qui doit être corrigé."
                return@setOnClickListener
            }
            val label = decisions.first { it.first == decision }.second
            confirm(label, if (decision == "approved") "La tâche sera marquée comme terminée (100 %)."
                else "La tâche repassera en « À corriger » et l'employé sera notifié.", "Confirmer") {
                submit.isEnabled = false
                call({ Api.reviewDeliverable(deliverableId, decision, text) }, onError = { e ->
                    submit.isEnabled = true
                    toast(e.message ?: "")
                }) {
                    toast("Décision enregistrée. L'employé a été notifié.")
                    finish()
                }
            }
        }
    }
}
