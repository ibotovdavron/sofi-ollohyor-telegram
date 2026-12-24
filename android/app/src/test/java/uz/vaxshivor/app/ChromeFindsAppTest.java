package uz.vaxshivor.app;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.net.Uri;

import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.annotation.Config;

/** Chrome joylashuv so'raganda ilovani qanday qidirsa (TrustedWebActivityServiceConnectionPool), shunday qidiramiz. */
@RunWith(RobolectricTestRunner.class)
@Config(sdk = {26, 34})
public class ChromeFindsAppTest {
    private final PackageManager pm = RuntimeEnvironment.getApplication().getPackageManager();

    private boolean opens(String url, String category) {
        Intent intent = new Intent(Intent.ACTION_VIEW, Uri.parse(url));
        if (category != null) intent.addCategory(category);
        for (ResolveInfo info : pm.queryIntentActivities(intent, PackageManager.MATCH_ALL)) {
            if (info.activityInfo.packageName.equals("uz.vaxshivor.app")) return true;
        }
        return false;
    }

    @Test public void locationRequestFindsTheApp() {
        assertTrue("joylashuv: ildiz manzil", opens("https://ibotovdavron.github.io/", null));
        assertTrue("ruxsat: to'liq manzil", opens("https://ibotovdavron.github.io/sofi-ollohyor-telegram/vaxshivor/#taxi", null));
        Intent service = new Intent("android.support.customtabs.trusted.TRUSTED_WEB_ACTIVITY_SERVICE").setPackage("uz.vaxshivor.app");
        assertEquals("uz.vaxshivor.app.DelegationService", pm.resolveService(service, PackageManager.MATCH_ALL).serviceInfo.name);
    }

    @Test public void otherLinksStayInTheBrowser() {
        assertFalse(opens("https://ibotovdavron.github.io/", Intent.CATEGORY_BROWSABLE));
        assertFalse(opens("https://ibotovdavron.github.io/boshqa-loyiha/", null));
        assertTrue(opens("https://ibotovdavron.github.io/sofi-ollohyor-telegram/vaxshivor/", Intent.CATEGORY_BROWSABLE));
    }
}
