package com.taskprogress.app.ui

import android.content.ActivityNotFoundException
import android.content.Intent
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.FileProvider
import com.taskprogress.app.R
import com.taskprogress.app.data.Api
import com.taskprogress.app.data.Deliverable
import java.io.File

object DeliverableView {

    /** Ligne de livrable avec ses décisions ; un appui télécharge et ouvre le fichier. */
    fun create(activity: AppCompatActivity, parent: ViewGroup, d: Deliverable, onReview: (() -> Unit)?): View {
        val view = inflate(parent, R.layout.row_deliverable)
        view.findViewById<ImageView>(R.id.deliverable_icon).setImageResource(fileIcon(d.extension))
        view.findViewById<TextView>(R.id.deliverable_name).text = d.originalName
        view.findViewById<TextView>(R.id.deliverable_meta).text =
            "v${d.version}  ·  ${formatFileSize(d.sizeBytes)}  ·  ${d.uploadedByName}  ·  ${formatDateTime(d.submittedAt)}"
        view.findViewById<TextView>(R.id.deliverable_status).asTag(deliverableStatusLabel(d.status), deliverableStatusColor(d.status))
        view.findViewById<TextView>(R.id.deliverable_note).apply {
            text = "« ${d.note} »"
            visibility = if (d.note.isEmpty()) View.GONE else View.VISIBLE
        }
        val reviews = view.findViewById<LinearLayout>(R.id.deliverable_reviews)
        d.reviews.forEach { r ->
            val box = inflate(reviews, R.layout.view_review)
            box.findViewById<View>(R.id.review_bar).setBackgroundColor(activity.color(deliverableStatusColor(r.decision)))
            box.findViewById<TextView>(R.id.review_title).text =
                "${deliverableStatusLabel(r.decision)} par ${r.reviewerName}  ·  ${formatDateTime(r.reviewedAt)}"
            box.findViewById<TextView>(R.id.review_comment).apply {
                text = r.comment
                visibility = if (r.comment.isEmpty()) View.GONE else View.VISIBLE
            }
            reviews.addView(box)
        }
        view.findViewById<Button>(R.id.deliverable_review).apply {
            visibility = if (onReview != null) View.VISIBLE else View.GONE
            setOnClickListener { onReview?.invoke() }
        }
        view.setOnClickListener { open(activity, d) }
        return view
    }

    /** Télécharge le livrable (contrôle d'accès par l'API) puis l'ouvre avec une application du téléphone. */
    fun open(activity: AppCompatActivity, d: Deliverable) {
        Toast.makeText(activity, "Téléchargement de ${d.originalName}…", Toast.LENGTH_SHORT).show()
        val folder = File(activity.cacheDir, "livrables")
        Api.run({ Api.downloadDeliverable(d, folder) }, { file ->
            if (activity.isFinishing) return@run
            val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.fileprovider", file)
            val intent = Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, d.mimeType.ifEmpty { "*/*" })
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            try {
                activity.startActivity(intent)
            } catch (e: ActivityNotFoundException) {
                Toast.makeText(activity, "Aucune application installée ne peut ouvrir ce type de fichier.", Toast.LENGTH_LONG).show()
            }
        }, { error ->
            Toast.makeText(activity, error.message, Toast.LENGTH_LONG).show()
        })
    }
}
