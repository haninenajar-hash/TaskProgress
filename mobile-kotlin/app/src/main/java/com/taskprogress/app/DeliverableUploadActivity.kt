package com.taskprogress.app

import android.net.Uri
import android.os.Bundle
import android.provider.OpenableColumns
import android.view.View
import android.widget.Button
import android.widget.ImageView
import android.widget.ProgressBar
import android.widget.TextView
import androidx.activity.result.contract.ActivityResultContracts
import com.google.android.material.textfield.TextInputEditText
import com.taskprogress.app.data.Api
import com.taskprogress.app.ui.BaseActivity
import com.taskprogress.app.ui.fileIcon
import com.taskprogress.app.ui.formatFileSize

/** Dépôt d'un livrable par l'employé responsable (PDF, DOCX, XLSX, PNG, JPG ; 10 Mo maximum). */
class DeliverableUploadActivity : BaseActivity() {

    companion object {
        private const val MAX_BYTES = 10 * 1024 * 1024
        private val EXTENSIONS = listOf("pdf", "docx", "xlsx", "png", "jpg", "jpeg")
        private val MIME_TYPES = arrayOf(
            "application/pdf",
            "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            "image/png", "image/jpeg",
        )
    }

    private val selectedTaskId by lazy { intent.getIntExtra("taskId", 0) }
    private var fileUri: Uri? = null
    private var fileName = ""
    private var fileSize = 0L

    /** Sélecteur de documents Android (Storage Access Framework). */
    private val picker = registerForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
        if (uri != null) onFilePicked(uri)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_deliverable_upload)
        setupToolbar("Déposer un livrable")
        findViewById<View>(R.id.pick).setOnClickListener { picker.launch(MIME_TYPES) }
        findViewById<Button>(R.id.submit).setOnClickListener { submit() }
        call({ Api.task(selectedTaskId) }) { t ->
            findViewById<TextView>(R.id.project_name).text = t.projectName
            findViewById<TextView>(R.id.task_title).text = t.title
            findViewById<TextView>(R.id.expected).text = t.expectedDeliverables.ifEmpty { "Non précisés par le manager." }
        }
    }

    private fun onFilePicked(uri: Uri) {
        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            if (cursor.moveToFirst()) {
                fileName = cursor.getString(cursor.getColumnIndexOrThrow(OpenableColumns.DISPLAY_NAME))
                fileSize = cursor.getLong(cursor.getColumnIndexOrThrow(OpenableColumns.SIZE))
            }
        }
        fileUri = uri
        val extension = fileName.substringAfterLast('.', "").lowercase()
        val error = when {
            extension !in EXTENSIONS -> "Format non accepté. Formats autorisés : PDF, DOCX, XLSX, PNG, JPG."
            fileSize > MAX_BYTES -> "Fichier trop volumineux (${formatFileSize(fileSize.toInt())}). Maximum : 10 Mo."
            fileSize == 0L -> "Le fichier est vide."
            else -> null
        }
        findViewById<ImageView>(R.id.pick_icon).setImageResource(fileIcon(extension))
        findViewById<TextView>(R.id.pick_title).text = fileName
        findViewById<TextView>(R.id.pick_subtitle).text = "${extension.uppercase()}  ·  ${formatFileSize(fileSize.toInt())}  ·  Appuyer pour changer"
        showFileError(error)
    }

    private fun showFileError(message: String?) {
        findViewById<TextView>(R.id.file_error).apply {
            text = message
            visibility = if (message == null) View.GONE else View.VISIBLE
        }
    }

    private fun submit() {
        val uri = fileUri
        if (uri == null) {
            showFileError("Sélectionnez un fichier.")
            return
        }
        if (findViewById<TextView>(R.id.file_error).visibility == View.VISIBLE) return
        val note = findViewById<TextInputEditText>(R.id.note).text.toString().trim()
        setUploading(true)
        call({
            val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
                ?: throw com.taskprogress.app.data.ApiException("Lecture du fichier impossible.")
            Api.uploadDeliverable(selectedTaskId, bytes, fileName, note)
        }, onError = { error ->
            setUploading(false)
            showFileError(error.fieldErrors["file"] ?: error.message)
        }) {
            toast("Livrable déposé. Le manager a été notifié.")
            finish()
        }
    }

    private fun setUploading(uploading: Boolean) {
        findViewById<Button>(R.id.submit).isEnabled = !uploading
        findViewById<ProgressBar>(R.id.uploading).visibility = if (uploading) View.VISIBLE else View.GONE
    }
}
