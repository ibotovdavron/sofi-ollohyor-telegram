package uz.vaxshivor.app;

import android.content.Context;
import android.location.Location;
import android.os.Bundle;
import android.os.RemoteException;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.browser.trusted.TrustedWebActivityCallbackRemote;

import com.google.androidbrowserhelper.locationdelegation.LocationDelegationExtraCommandHandler;
import com.google.androidbrowserhelper.trusted.ExtraCommandHandler;

/** Chrome'dan keladigan joylashuv buyruqlari. Ruxsat so'rash kutubxonada qoladi, tinglash — LocationFeed'da. */
class LocationCommandHandler implements ExtraCommandHandler {
    private final ExtraCommandHandler permission = new LocationDelegationExtraCommandHandler();
    private LocationFeed feed;

    @NonNull
    @Override
    public synchronized Bundle handleExtraCommand(Context context, String command, Bundle args,
            @Nullable TrustedWebActivityCallbackRemote callback) {
        Bundle result = new Bundle();
        if ("startLocation".equals(command)) {
            if (feed == null) feed = new LocationFeed(context);
            if (callback != null) feed.start(sink(callback), args != null && args.getBoolean("enableHighAccuracy"));
            result.putBoolean(EXTRA_COMMAND_SUCCESS, callback != null);
            return result;
        }
        if ("stopLocation".equals(command)) {
            if (feed != null) feed.stop();
            result.putBoolean(EXTRA_COMMAND_SUCCESS, true);
            return result;
        }
        return permission.handleExtraCommand(context, command, args, callback);
    }

    synchronized void close() {
        if (feed != null) feed.stop();
    }

    private LocationFeed.Sink sink(TrustedWebActivityCallbackRemote callback) {
        return new LocationFeed.Sink() {
            @Override public void onLocation(Location location) { send("onNewLocationAvailable", toBundle(location)); }
            @Override public void onError(String message) {
                Bundle data = new Bundle();
                data.putString("message", message);
                send("onNewLocationError", data);   // Chrome aynan shu nomni kutadi (kutubxonadagi nom boshqa)
            }
            private void send(String name, Bundle data) {
                try {
                    callback.runExtraCallback(name, data);
                } catch (RemoteException e) {
                    close();   // brauzer yopilgan
                }
            }
        };
    }

    static Bundle toBundle(Location location) {
        Bundle data = new Bundle();
        data.putDouble("latitude", location.getLatitude());
        data.putDouble("longitude", location.getLongitude());
        data.putLong("timeStamp", location.getTime());
        if (location.hasAltitude()) data.putDouble("altitude", location.getAltitude());
        if (location.hasAccuracy()) data.putDouble("accuracy", location.getAccuracy());
        if (location.hasBearing()) data.putDouble("bearing", location.getBearing());
        if (location.hasSpeed()) data.putDouble("speed", location.getSpeed());
        return data;
    }
}
