package io.didomi.fluttersdk

import android.app.Activity
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.View
import android.view.ViewGroup
import android.webkit.WebView
import androidx.activity.ComponentActivity
import androidx.activity.OnBackPressedCallback

/**
 * Displays the consent UI in manual mode (`handleConsentUIAutomatically = false`).
 *
 * The view received with the ConsentUIReady event is kept as pending UI, and attached full screen
 * to the current Activity when the app calls `showConsentUI`. It is removed and released when
 * the SDK triggers the ConsentUIFinished event.
 *
 * Note: the methods of `io.didomi.sdk.webview.DidomiConsentWebView` (`handleBackNavigation`, `cleanup`) are called
 * by reflection, as this class is obfuscated in the Android SDK 2.56.0 (it can not be referenced at compile time).
 */
class ConsentUIPresenter {

    /** View received with the last ConsentUIReady event, until the ConsentUIFinished event */
    private var pendingView: View? = null

    /** True once the app asked to display the pending view, until the ConsentUIFinished event */
    private var isDisplayRequested = false

    /** Back callback registered while the pending view is attached to the Activity */
    private var backCallback: OnBackPressedCallback? = null

    /** The current Activity, where the consent UI is displayed */
    private var activity: Activity? = null

    /**
     * Update the current Activity. If the consent UI is displayed, it is moved to the new Activity
     * (or removed from the screen if there is no Activity anymore, until a new one is attached).
     */
    fun setActivity(activity: Activity?) = runOnMainThread {
        if (this.activity === activity) return@runOnMainThread
        this.activity = activity
        if (isDisplayRequested) {
            removeFromScreen()
            activity?.also { attach(it) }
        }
    }

    /** The SDK triggered ConsentUIReady: keep the view, and display it right away if a consent UI is already displayed */
    fun onConsentUIReady(view: View?) = runOnMainThread {
        val wasDisplayed = isDisplayRequested
        removeFromScreen()
        pendingView = view
        isDisplayRequested = false
        if (wasDisplayed) {
            show()
        }
    }

    /** Display the pending consent UI full screen on top of the current Activity */
    fun show() = runOnMainThread {
        if (pendingView == null) {
            Log.w(TAG, "showConsentUI: no consent UI is pending (wait for the onConsentUIReady event)")
            return@runOnMainThread
        }
        if (isDisplayRequested) {
            Log.w(TAG, "showConsentUI: the consent UI is already displayed")
            return@runOnMainThread
        }
        isDisplayRequested = true
        activity?.also { attach(it) } ?: Log.w(TAG, "showConsentUI: no activity available, the consent UI will be displayed when an activity is attached")
    }

    /** The SDK triggered ConsentUIFinished: remove the view from the screen and release it */
    fun onConsentUIFinished(view: View?) = runOnMainThread {
        val finishedView = view ?: pendingView
        if (finishedView == null || finishedView === pendingView) {
            removeFromScreen()
            pendingView = null
            isDisplayRequested = false
        }
        finishedView?.also { releaseView(it) }
    }

    private fun attach(activity: Activity) {
        val view = pendingView ?: return
        val content = activity.findViewById<ViewGroup>(android.R.id.content)
        if (content == null) {
            Log.w(TAG, "showConsentUI: the activity has no content view")
            return
        }
        (view.parent as? ViewGroup)?.removeView(view)
        content.addView(view, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))

        if (activity is ComponentActivity) {
            val callback = object : OnBackPressedCallback(true) {
                override fun handleOnBackPressed() {
                    // The consent notice can not be dismissed with the Back button: the Back press is always consumed
                    callConsentWebViewMethod(view, "handleBackNavigation")
                }
            }
            activity.onBackPressedDispatcher.addCallback(activity, callback)
            backCallback = callback
        } else {
            Log.w(TAG, "showConsentUI: the activity is not a ComponentActivity, the Back button is not handled by the consent UI")
        }
    }

    private fun removeFromScreen() {
        backCallback?.remove()
        backCallback = null
        pendingView?.also { view -> (view.parent as? ViewGroup)?.removeView(view) }
    }

    /** Release the consent WebView with `DidomiConsentWebView.cleanup()`, or destroy it if this method is not available */
    private fun releaseView(view: View) {
        if (!callConsentWebViewMethod(view, "cleanup")) {
            (view.parent as? ViewGroup)?.removeView(view)
            (view as? WebView)?.destroy()
        }
    }

    /** Call a public method without parameter of `DidomiConsentWebView`. Return false if the method is not available */
    // TODO: Once the Android SDK keeps DidomiConsentWebView (CMP-7452), reference it directly: cast the view and call
    // cleanup() / handleBackNavigation() instead of calling them by name, and remove the fallbacks.
    private fun callConsentWebViewMethod(view: View, methodName: String): Boolean = try {
        view.javaClass.getMethod(methodName).invoke(view)
        true
    } catch (e: ReflectiveOperationException) {
        Log.w(TAG, "DidomiConsentWebView.$methodName() is not available: ${e.javaClass.simpleName}")
        false
    }

    private fun runOnMainThread(action: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            action()
        } else {
            Handler(Looper.getMainLooper()).post(action)
        }
    }

    private companion object {
        const val TAG = "DidomiFlutter"
    }
}
