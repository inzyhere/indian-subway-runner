package online.inzy.rail;

import android.Manifest;
import android.app.Activity;
import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Build;
import com.android.billingclient.api.*;
import com.google.firebase.FirebaseApp;
import com.google.firebase.messaging.FirebaseMessaging;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;
import org.json.JSONObject;
import java.util.Collections;
import java.util.concurrent.ConcurrentLinkedQueue;

/** Optional account actions. No sign-in, SDK registration or purchase at boot. */
public final class RailPlatform extends GodotPlugin {
    private static final String SKU = "rail_supporter";
    private final ConcurrentLinkedQueue<String> out = new ConcurrentLinkedQueue<>();
    private BillingClient billing;
    private ProductDetails details;
    private boolean connecting;

    public RailPlatform(Godot godot) { super(godot); }
    @Override public String getPluginName() { return "RailPlatform"; }
    @UsedByGodot public String pollRail() {
        String event = out.poll();
        return event == null ? "" : event;
    }
    private void event(String kind,String value) {
        try { out.add(new JSONObject().put("type",kind).put("value",value).toString()); }
        catch (Exception ignored) { /* Only constant JSON member names. */ }
    }
    private boolean permission(Activity activity) {
        if (Build.VERSION.SDK_INT < 33 || activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)
                == PackageManager.PERMISSION_GRANTED) return true;
        activity.requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS},2301);
        event("notice","Grant notification permission, then tap again.");
        return false;
    }
    @UsedByGodot public void reminders(boolean enabled) {
        Activity a=getActivity();
        if(a==null)return;
        a.runOnUiThread(()->{
            if (enabled && !permission(a)) return;
            PendingIntent intent = PendingIntent.getBroadcast(a,2302,new Intent(a,RailReminder.class),
                PendingIntent.FLAG_UPDATE_CURRENT|PendingIntent.FLAG_IMMUTABLE);
            AlarmManager alarms=(AlarmManager)a.getSystemService(Context.ALARM_SERVICE);
            alarms.cancel(intent);
            if(enabled)alarms.setInexactRepeating(AlarmManager.RTC_WAKEUP,
                System.currentTimeMillis()+AlarmManager.INTERVAL_DAY,
                AlarmManager.INTERVAL_DAY,intent);
            event("notice",enabled?"Daily reminder enabled.":"Daily reminder off.");
        });
    }
    @UsedByGodot public void alerts(boolean enabled) {
        Activity a=getActivity();
        if(a==null)return;
        a.runOnUiThread(()->{
            if(enabled&&!permission(a))return;
            try {
                FirebaseApp app=FirebaseApp.getApps(a).isEmpty()?FirebaseApp.initializeApp(a):FirebaseApp.getInstance();
                if(app==null){event("notice","Push service is not configured.");return;}
                FirebaseMessaging client=FirebaseMessaging.getInstance();
                client.setAutoInitEnabled(enabled);
                a.getSharedPreferences("rail",0).edit().putBoolean("alerts",enabled).apply();
                if(!enabled){
                    client.deleteToken();
                    event("off","");
                    return;
                }
                client.getToken().addOnSuccessListener(t->event("token",t))
                    .addOnFailureListener(e->event("notice","Could not register for alerts."));
            }catch(RuntimeException ignored){event("notice","Push service is not configured.");}
        });
    }
    @UsedByGodot public void checkStore() {
        Activity a=getActivity();
        if(a==null)return;
        a.runOnUiThread(()->{
            if(billing!=null&&billing.isReady()){query();return;}
            if(connecting)return;
            connecting=true;
            if(billing!=null)billing.endConnection();
            billing=BillingClient.newBuilder(a).setListener(this::updated)
                .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
                .build();
            billing.startConnection(new BillingClientStateListener(){
                public void onBillingServiceDisconnected(){connecting=false;details=null;}
                public void onBillingSetupFinished(BillingResult result){
                    connecting=false;
                    if(result.getResponseCode()==BillingClient.BillingResponseCode.OK)query();
                    else event("notice","Google Play is unavailable.");
                }
            });
        });
    }
    private void query() {
        details=null;
        QueryProductDetailsParams.Product product=QueryProductDetailsParams.Product.newBuilder()
            .setProductId(SKU).setProductType(BillingClient.ProductType.INAPP).build();
        billing.queryProductDetailsAsync(QueryProductDetailsParams.newBuilder()
            .setProductList(Collections.singletonList(product)).build(),(result,response)->{
                if(result.getResponseCode()!=BillingClient.BillingResponseCode.OK ||
                    response.getProductDetailsList().isEmpty()){
                    event("notice","Supporter badge is not listed on Google Play.");return;
                }
                ProductDetails entry=response.getProductDetailsList().get(0);
                if(entry.getOneTimePurchaseOfferDetails()==null)return;
                details=entry;
                event("price",entry.getOneTimePurchaseOfferDetails().getFormattedPrice());
            });
        billing.queryPurchasesAsync(QueryPurchasesParams.newBuilder()
            .setProductType(BillingClient.ProductType.INAPP).build(),this::updated);
    }
    @UsedByGodot public void purchaseBadge(String account){
        Activity a=getActivity();
        if(a==null || account==null || !account.matches("[0-9a-f]{64}"))return;
        a.runOnUiThread(()->{
            if(billing==null||!billing.isReady()||details==null){
                event("notice","Refresh the price first.");return;
            }
            BillingFlowParams.ProductDetailsParams.Builder entry=
                BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(details);
            String token=details.getOneTimePurchaseOfferDetails().getOfferToken();
            if(token!=null&&!token.isEmpty())entry.setOfferToken(token);
            BillingResult result=billing.launchBillingFlow(a,BillingFlowParams.newBuilder()
                .setObfuscatedAccountId(account)
                .setProductDetailsParamsList(Collections.singletonList(entry.build())).build());
            if(result.getResponseCode()!=BillingClient.BillingResponseCode.OK)
                event("notice","Purchase did not start. Refresh the store.");
        });
    }
    private void updated(BillingResult result, java.util.List<Purchase> purchases){
        if(result.getResponseCode()==BillingClient.BillingResponseCode.USER_CANCELED){
            event("notice","Purchase cancelled.");return;
        }
        if(result.getResponseCode()!=BillingClient.BillingResponseCode.OK||purchases==null)return;
        for(Purchase p:purchases){
            if(!p.getProducts().contains(SKU))continue;
            if(p.getPurchaseState()==Purchase.PurchaseState.PURCHASED)
                event("receipt",p.getPurchaseToken());
            else event("notice","Purchase pending on Google Play.");
        }
    }
    @Override public void onMainDestroy(){
        if(billing!=null)billing.endConnection();
        super.onMainDestroy();
    }
}
