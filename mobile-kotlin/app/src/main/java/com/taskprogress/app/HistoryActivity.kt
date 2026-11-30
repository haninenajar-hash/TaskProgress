package com.taskprogress.app

import android.os.Bundle
import android.widget.LinearLayout
import com.taskprogress.app.data.Api
import com.taskprogress.app.ui.BaseActivity
import com.taskprogress.app.ui.addPanel
import com.taskprogress.app.ui.bindHistory
import com.taskprogress.app.ui.fillRows

/** Historique d'activité complet (100 dernières actions). */
class HistoryActivity : BaseActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_scroll)
        setupToolbar("Historique d'activité")
        load()
    }

    private fun load() {
        val content = findViewById<LinearLayout>(R.id.content)
        showLoading()
        call({ Api.activity(100) }, onError = { showError(it.message ?: "") { load() } }) { entries ->
            showContent()
            content.removeAllViews()
            content.setPadding(0, (12 * resources.displayMetrics.density).toInt(), 0, content.paddingBottom)
            content.addPanel().fillRows(entries, R.layout.row_history, "Aucune activité enregistrée") { row, entry -> bindHistory(row, entry) }
        }
    }
}
