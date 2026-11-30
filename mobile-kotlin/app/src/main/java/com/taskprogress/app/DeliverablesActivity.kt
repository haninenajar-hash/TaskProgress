package com.taskprogress.app

import android.content.Intent
import android.os.Bundle
import com.google.android.material.appbar.MaterialToolbar
import com.taskprogress.app.data.Api
import com.taskprogress.app.ui.DeliverableAdapter
import com.taskprogress.app.ui.ListScreen

/** Onglet « Validation » du manager : livrables à examiner et historique des décisions. */
class DeliverablesActivity : ListScreen() {

    private var filter = "submitted"
    private lateinit var toolbar: MaterialToolbar

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_list)
        toolbar = setupToolbar("Validation des livrables", back = false)
        addNotificationBell(toolbar)
        showTabBar(R.id.nav_validation)
        addSegments(listOf("submitted" to "À valider", "all" to "Tous les livrables"), filter) {
            filter = it
            load()
        }
    }

    override fun onResume() {
        super.onResume()
        load()
        refreshBell(toolbar)
    }

    private fun load() {
        showLoading()
        call({ Api.deliverables(filter) }, onError = { showError(it.message ?: "") { load() } }) { items ->
            list.adapter = DeliverableAdapter(this, items)
            list.setOnItemClickListener { _, _, position, _ ->
                startActivity(Intent(this, DeliverableReviewActivity::class.java).putExtra("deliverableId", items[position].id))
            }
            showList(items.size, if (filter == "submitted") "Aucun livrable à valider" else "Aucun livrable",
                "Les livrables déposés par vos employés apparaîtront ici.")
        }
    }
}
