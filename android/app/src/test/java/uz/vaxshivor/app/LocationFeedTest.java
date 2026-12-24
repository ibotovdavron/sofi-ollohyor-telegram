package uz.vaxshivor.app;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;
import static org.robolectric.Shadows.shadowOf;

import android.Manifest;
import android.app.Application;
import android.content.Context;
import android.location.Location;
import android.location.LocationManager;
import android.os.Looper;

import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.annotation.Config;
import org.robolectric.shadows.ShadowLocationManager;

import java.util.ArrayList;
import java.util.List;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = {26, 34})
public class LocationFeedTest {
    private final List<Location> got = new ArrayList<>();
    private final List<String> errors = new ArrayList<>();
    private Application app;
    private ShadowLocationManager gps;
    private LocationFeed feed;
    private final LocationFeed.Sink sink = new LocationFeed.Sink() {
        @Override public void onLocation(Location l) { got.add(l); }
        @Override public void onError(String m) { errors.add(m); }
    };

    @Before public void setUp() {
        app = RuntimeEnvironment.getApplication();
        gps = shadowOf((LocationManager) app.getSystemService(Context.LOCATION_SERVICE));
        gps.setLocationEnabled(true);
        gps.setProviderEnabled(LocationManager.GPS_PROVIDER, true);
        gps.setProviderEnabled(LocationManager.NETWORK_PROVIDER, true);
        feed = new LocationFeed(app);
    }

    private void allow() {
        shadowOf(app).grantPermissions(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION);
    }

    private void start() { feed.start(sink, true); idle(); }
    private static void idle() { shadowOf(Looper.getMainLooper()).idle(); }

    private static Location at(String provider, double lat, float accuracy, long ageMs) {
        Location l = new Location(provider);
        l.setLatitude(lat); l.setLongitude(67.9); l.setAccuracy(accuracy);
        l.setTime(System.currentTimeMillis() - ageMs);
        l.setElapsedRealtimeNanos(android.os.SystemClock.elapsedRealtimeNanos());
        return l;
    }

    @Test public void waitsUntilGpsWakesUp() {
        allow(); start();
        assertTrue(got.isEmpty()); assertTrue(errors.isEmpty());
        gps.simulateLocation(at(LocationManager.GPS_PROVIDER, 38.4, 8, 0)); idle();
        assertEquals(1, got.size()); assertEquals(38.4, got.get(0).getLatitude(), 0);
    }

    @Test public void saysWhenLocationIsOffOrNotAllowed() {
        start();
        assertEquals("Location permission is not granted.", errors.get(0));
        allow(); gps.setLocationEnabled(false); start();
        assertEquals("Location is turned off.", errors.get(1));
    }

    @Test public void stopStopsUpdates() {
        allow(); start(); feed.stop(); idle();
        gps.simulateLocation(at(LocationManager.GPS_PROVIDER, 38.4, 8, 0)); idle();
        assertTrue(got.isEmpty());
    }

    @Test public void ignoresOldAndLessAccuratePoints() {
        allow(); start();
        feed.accept(at("fused", 38.1, 10, LocationFeed.MAX_AGE_MS + 5000));
        assertTrue(got.isEmpty());
        Location good = at("fused", 38.4, 10, 1000);
        feed.accept(good);
        feed.accept(at("network", 38.9, 1500, 0));
        assertEquals(1, got.size());
        assertFalse(LocationFeed.isBetter(at("network", 38.9, 1500, 0), good));
        assertTrue(LocationFeed.isBetter(at("network", 38.9, 1500, 0), at("fused", 38.4, 10, 15000)));
    }

    @Test public void bundleKeysMatchWhatChromeReads() {
        android.os.Bundle b = LocationCommandHandler.toBundle(at("gps", 38.4, 8, 0));
        assertEquals(38.4, b.getDouble("latitude"), 0); assertEquals(67.9, b.getDouble("longitude"), 0);
        assertEquals(8, b.getDouble("accuracy"), .01); assertTrue(b.getLong("timeStamp") > 0);
    }
}
