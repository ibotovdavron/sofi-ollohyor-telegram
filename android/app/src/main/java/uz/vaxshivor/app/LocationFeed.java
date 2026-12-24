package uz.vaxshivor.app;

import android.Manifest;
import android.annotation.SuppressLint;
import android.content.Context;
import android.content.pm.PackageManager;
import android.location.Location;
import android.location.LocationListener;
import android.location.LocationManager;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;

import androidx.core.location.LocationManagerCompat;

import com.google.android.gms.common.ConnectionResult;
import com.google.android.gms.common.GoogleApiAvailability;
import com.google.android.gms.location.FusedLocationProviderClient;
import com.google.android.gms.location.LocationCallback;
import com.google.android.gms.location.LocationRequest;
import com.google.android.gms.location.LocationResult;
import com.google.android.gms.location.LocationServices;
import com.google.android.gms.location.Priority;

/**
 * Telefon joylashuvini saytga uzatadi: Google xizmati, GPS va tarmoq birga tinglanadi.
 *
 * Google'ning tayyor "locationdelegation" kutubxonasi "joylashuv hozircha yo'q" signalidan keyin
 * tinglashni jimgina to'xtatadi va GPS uyg'onguncha kutmaydi. Bu sinf sayt to'xtatmaguncha kutadi.
 */
class LocationFeed {
    interface Sink {
        void onLocation(Location location);
        void onError(String message);
    }

    /** Shundan eski joylashuv "hozirgi joy" sifatida yuborilmaydi. */
    static final long MAX_AGE_MS = 2 * 60 * 1000;
    /** Aniqroq nuqta shuncha vaqt yangilanmasa, taxminiyrog'i ham qabul qilinadi. */
    static final long KEEP_BETTER_MS = 10 * 1000;

    private final Context context;
    private final LocationManager manager;
    private final Handler main = new Handler(Looper.getMainLooper());
    private FusedLocationProviderClient fused;
    private Sink sink;
    private Location best;

    private final LocationCallback fusedListener = new LocationCallback() {
        @Override
        public void onLocationResult(LocationResult result) {
            accept(result.getLastLocation());
        }
        // onLocationAvailability ataylab yo'q: "hozircha yo'q" degani "to'xta" degani emas.
    };

    // Eski Android'larda bu metodlar majburiy, shuning uchun lambda ishlatilmaydi.
    private final LocationListener systemListener = new LocationListener() {
        @Override public void onLocationChanged(Location location) { accept(location); }
        @Override public void onStatusChanged(String provider, int status, Bundle extras) { }
        @Override public void onProviderEnabled(String provider) { }
        @Override public void onProviderDisabled(String provider) { }
    };

    LocationFeed(Context context) {
        this.context = context.getApplicationContext();
        this.manager = (LocationManager) this.context.getSystemService(Context.LOCATION_SERVICE);
    }

    void start(Sink newSink, boolean highAccuracy) {
        main.post(() -> begin(newSink, highAccuracy));
    }

    void stop() {
        main.post(this::end);
    }

    @SuppressLint("MissingPermission")
    private void begin(Sink newSink, boolean highAccuracy) {
        end();
        boolean fine = granted(Manifest.permission.ACCESS_FINE_LOCATION);
        if (!fine && !granted(Manifest.permission.ACCESS_COARSE_LOCATION)) {
            newSink.onError("Location permission is not granted.");
            return;
        }
        if (manager == null || !LocationManagerCompat.isLocationEnabled(manager)) {
            newSink.onError("Location is turned off.");
            return;
        }
        sink = newSink;
        if (GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(context) == ConnectionResult.SUCCESS) {
            try {
                fused = LocationServices.getFusedLocationProviderClient(context);
                int priority = highAccuracy && fine ? Priority.PRIORITY_HIGH_ACCURACY : Priority.PRIORITY_BALANCED_POWER_ACCURACY;
                fused.requestLocationUpdates(new LocationRequest.Builder(priority, 2000).build(), fusedListener, Looper.getMainLooper());
                fused.getLastLocation().addOnSuccessListener(this::accept);
            } catch (RuntimeException e) {
                fused = null;   // quyidagi tizim manbalari ishlayveradi
            }
        }
        listen(LocationManager.NETWORK_PROVIDER);
        if (fine && highAccuracy) listen(LocationManager.GPS_PROVIDER);
    }

    @SuppressLint("MissingPermission")
    private void listen(String provider) {
        try {
            if (!manager.getAllProviders().contains(provider)) return;
            manager.requestLocationUpdates(provider, 2000, 0, systemListener, Looper.getMainLooper());
            accept(manager.getLastKnownLocation(provider));
        } catch (SecurityException | IllegalArgumentException e) {
            // Bu manba mavjud emas; qolganlari ishlayveradi.
        }
    }

    private void end() {
        sink = null;
        best = null;
        if (fused != null) fused.removeLocationUpdates(fusedListener);
        fused = null;
        if (manager != null) manager.removeUpdates(systemListener);
    }

    private boolean granted(String permission) {
        return context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED;
    }

    void accept(Location location) {
        if (sink == null || location == null) return;
        if (System.currentTimeMillis() - location.getTime() > MAX_AGE_MS) return;
        if (!isBetter(location, best)) return;
        best = location;
        sink.onLocation(location);
    }

    static boolean isBetter(Location next, Location current) {
        if (current == null) return true;
        long newer = next.getTime() - current.getTime();
        if (newer < 0) return false;
        return newer > KEEP_BETTER_MS || !current.hasAccuracy()
                || (next.hasAccuracy() && next.getAccuracy() <= current.getAccuracy() * 1.5f);
    }
}
