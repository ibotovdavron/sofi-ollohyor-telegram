package uz.vaxshivor.app;

/** Saytdagi joylashuv so'rovlarini Android'ning joylashuv ruxsatiga ulaydi. */
public class DelegationService extends com.google.androidbrowserhelper.trusted.DelegationService {
    private final LocationCommandHandler location = new LocationCommandHandler();

    @Override
    public void onCreate() {
        super.onCreate();
        registerExtraCommandHandler(location);
    }

    @Override
    public void onDestroy() {
        location.close();
        super.onDestroy();
    }
}
