package com.taskprogress.app.ui

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.view.ViewGroup
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowCompat
import androidx.core.view.ViewCompat
import android.view.View
import android.widget.Button
import android.widget.TextView
import android.widget.Toast
import androidx.activity.OnBackPressedCallback
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import com.google.android.material.appbar.MaterialToolbar
import com.google.android.material.bottomnavigation.BottomNavigationView
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import com.taskprogress.app.DashboardActivity
import com.taskprogress.app.DeliverablesActivity
import com.taskprogress.app.LoginActivity
import com.taskprogress.app.NotificationsActivity
import com.taskprogress.app.ProfileActivity
import com.taskprogress.app.ProjectsActivity
import com.taskprogress.app.R
import com.taskprogress.app.TasksActivity
import com.taskprogress.app.TeamActivity
import com.taskprogress.app.data.Api
import com.taskprogress.app.data.ApiException
import com.taskprogress.app.data.Session

/**
 * Comportements communs à tous les écrans : barre du haut, navigation par onglets selon le rôle,
 * appels réseau (avec retour à la connexion si la session a expiré), états chargement / erreur.
 */
abstract class BaseActivity : AppCompatActivity() {

    protected val isManager get() = Session.user?.isManager == true

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Session.init(this)
    }

    // --------------------------------------------------------------- Barre du haut

    protected fun setupToolbar(title: String, back: Boolean = true): MaterialToolbar {
        val toolbar = findViewById<MaterialToolbar>(R.id.toolbar)
        toolbar.title = title
        if (back) {
            toolbar.setNavigationIcon(R.drawable.ic_arrow_back)
            toolbar.setNavigationContentDescription("Retour")
            toolbar.setNavigationOnClickListener { finish() }
        }
        return toolbar
    }

    /**
     * En-tête sombre (couleur « abysse ») prolongé sous la barre d'état, icônes système claires.
     * La marge système du bas est appliquée à [bottom], qui garde un fond clair (barre d'onglets, formulaire…).
     */
    protected fun darkSystemBars(bottom: View, toolbar: MaterialToolbar? = null) {
        val root = findViewById<ViewGroup>(android.R.id.content).getChildAt(0)
        root.fitsSystemWindows = false
        root.setBackgroundColor(color(R.color.abyss))
        WindowCompat.getInsetsController(window, window.decorView).isAppearanceLightStatusBars = false
        val bottomPadding = bottom.paddingBottom
        ViewCompat.setOnApplyWindowInsetsListener(root) { view, insets ->
            val bars = insets.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.ime())
            view.setPadding(0, bars.top, 0, 0)
            bottom.setPadding(bottom.paddingLeft, bottom.paddingTop, bottom.paddingRight, bottomPadding + bars.bottom)
            insets
        }
        root.requestApplyInsets()
        toolbar?.let {
            it.setBackgroundColor(color(R.color.abyss))
            it.setTitleTextColor(color(R.color.white))
            it.navigationIcon?.setTint(color(R.color.white))
            it.overflowIcon?.setTint(color(R.color.white))
            findViewById<View>(R.id.toolbar_divider)?.visibility = View.GONE
        }
    }

    /** Teinte en blanc les icônes ajoutées à une barre du haut sombre. */
    protected fun whiteToolbarIcons(toolbar: MaterialToolbar) {
        for (i in 0 until toolbar.menu.size()) {
            val item = toolbar.menu.getItem(i)
            item.icon?.mutate()?.setTint(color(R.color.white))
            item.actionView?.findViewById<android.widget.ImageView>(R.id.bell_icon)?.setColorFilter(color(R.color.white))
        }
    }

    /** Ajoute la cloche des notifications (manager) avec le nombre de non-lues. */
    protected fun addNotificationBell(toolbar: MaterialToolbar) {
        val item = toolbar.menu.add(0, R.id.bell, 0, "Notifications")
        item.setActionView(R.layout.view_bell)
        item.setShowAsAction(android.view.MenuItem.SHOW_AS_ACTION_ALWAYS)
        item.actionView?.setOnClickListener { startActivity(Intent(this, NotificationsActivity::class.java)) }
        refreshBell(toolbar)
    }

    protected fun refreshBell(toolbar: MaterialToolbar) {
        val bell = toolbar.menu.findItem(R.id.bell)?.actionView ?: return
        call({ Api.unreadCount() }, onError = {}) { count ->
            bell.findViewById<TextView>(R.id.bell_count).apply {
                text = "$count"
                visibility = if (count > 0) View.VISIBLE else View.GONE
            }
            bell.contentDescription = if (count > 0) "Notifications, $count non lues" else "Notifications"
        }
    }

    // --------------------------------------------------------------- Onglets

    private val managerTabs = mapOf(
        R.id.nav_home to DashboardActivity::class.java,
        R.id.nav_projects to ProjectsActivity::class.java,
        R.id.nav_tasks to TasksActivity::class.java,
        R.id.nav_validation to DeliverablesActivity::class.java,
        R.id.nav_team to TeamActivity::class.java,
    )
    private val employeeTabs = mapOf(
        R.id.nav_home to DashboardActivity::class.java,
        R.id.nav_projects to ProjectsActivity::class.java,
        R.id.nav_tasks to TasksActivity::class.java,
        R.id.nav_notifications to NotificationsActivity::class.java,
        R.id.nav_profile to ProfileActivity::class.java,
    )

    /** Installe la barre d'onglets ; le retour depuis un onglet ramène à l'accueil, puis quitte. */
    protected fun setupBottomNav(selectedId: Int) {
        val nav = findViewById<BottomNavigationView>(R.id.bottom_nav)
        nav.menu.clear()
        nav.inflateMenu(if (isManager) R.menu.menu_nav_manager else R.menu.menu_nav_employee)
        nav.menu.findItem(selectedId)?.isChecked = true
        val tabs = if (isManager) managerTabs else employeeTabs
        nav.setOnItemSelectedListener { item ->
            if (item.itemId != selectedId) openTab(tabs.getValue(item.itemId))
            true
        }
        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() {
                if (selectedId == R.id.nav_home) finishAffinity() else openTab(DashboardActivity::class.java)
            }
        })
        if (!isManager) refreshTabBadge(nav)
    }

    private fun openTab(target: Class<out Activity>) {
        startActivity(Intent(this, target).addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT))
        if (Build.VERSION.SDK_INT >= 34) {
            overrideActivityTransition(OVERRIDE_TRANSITION_OPEN, 0, 0)
        } else {
            @Suppress("DEPRECATION")
            overridePendingTransition(0, 0)
        }
    }

    /** Badge de l'onglet Notifications (employé). */
    protected fun refreshTabBadge(nav: BottomNavigationView = findViewById(R.id.bottom_nav)) {
        call({ Api.unreadCount() }, onError = {}) { count ->
            val badge = nav.getOrCreateBadge(R.id.nav_notifications)
            badge.isVisible = count > 0
            badge.number = count
            badge.backgroundColor = color(R.color.danger)
        }
    }

    // --------------------------------------------------------------- Réseau local (Android 17+)

    private var afterLocalNetwork: (() -> Unit)? = null

    private val localNetworkRequest = registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (!granted) toast("Sans l'accès au réseau local, l'application ne peut pas joindre le serveur de l'entreprise.")
        afterLocalNetwork?.invoke()
        afterLocalNetwork = null
    }

    /**
     * Depuis Android 17, une application doit être autorisée à joindre une adresse du réseau local
     * (serveur de l'entreprise, ou 10.0.2.2 depuis l'émulateur). On demande la permission si besoin, puis on lance [action].
     */
    protected fun withLocalNetworkAccess(action: () -> Unit) {
        val permission = "android.permission.ACCESS_LOCAL_NETWORK"
        val needed = Build.VERSION.SDK_INT >= 37 && isLocalAddress(Session.apiUrl) &&
            checkSelfPermission(permission) != PackageManager.PERMISSION_GRANTED
        if (!needed) {
            action()
            return
        }
        afterLocalNetwork = action
        localNetworkRequest.launch(permission)
    }

    private fun isLocalAddress(url: String): Boolean {
        val host = Uri.parse(url).host ?: return false
        return host == "localhost" || Regex("""^(10\.|127\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.)""").containsMatchIn(host)
    }

    // --------------------------------------------------------------- Appels réseau

    /**
     * Lance [task] en arrière-plan. Le résultat est ignoré si l'écran a été fermé entre-temps.
     * Une erreur 401 (session expirée) renvoie à l'écran de connexion.
     */
    protected fun <T> call(task: () -> T, onError: ((ApiException) -> Unit)? = null, onSuccess: (T) -> Unit) {
        Api.run(task, { result ->
            if (!isFinishing && !isDestroyed) onSuccess(result)
        }, { error ->
            if (isFinishing || isDestroyed) return@run
            if (error.statusCode == 401 && Session.token != null) {
                sessionExpired()
            } else if (onError != null) {
                onError(error)
            } else {
                toast(error.message ?: "Erreur")
            }
        })
    }

    private fun sessionExpired() {
        Session.clear()
        startActivity(Intent(this, LoginActivity::class.java)
            .putExtra("message", "Votre session a expiré. Veuillez vous reconnecter.")
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK))
    }

    // --------------------------------------------------------------- États de l'écran

    protected fun showLoading() {
        findViewById<View>(R.id.state_view)?.visibility = View.VISIBLE
        findViewById<View>(R.id.state_progress)?.visibility = View.VISIBLE
        findViewById<View>(R.id.state_error)?.visibility = View.GONE
    }

    protected fun showContent() {
        findViewById<View>(R.id.state_view)?.visibility = View.GONE
    }

    protected fun showError(message: String, retry: () -> Unit) {
        findViewById<View>(R.id.state_view)?.visibility = View.VISIBLE
        findViewById<View>(R.id.state_progress)?.visibility = View.GONE
        findViewById<View>(R.id.state_error)?.visibility = View.VISIBLE
        findViewById<TextView>(R.id.state_error_text)?.text = message
        findViewById<Button>(R.id.state_retry)?.setOnClickListener { retry() }
    }

    // --------------------------------------------------------------- Messages

    protected fun toast(message: String) = Toast.makeText(this, message, Toast.LENGTH_LONG).show()

    protected fun confirm(title: String, message: String, action: String, onConfirm: () -> Unit) {
        MaterialAlertDialogBuilder(this)
            .setTitle(title)
            .setMessage(message)
            .setNegativeButton("Annuler", null)
            .setPositiveButton(action) { _, _ -> onConfirm() }
            .show()
    }
}
