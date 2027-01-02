package online.inzy.rail;

import android.app.*;
import android.content.*;
import android.os.Build;
import android.content.pm.PackageManager;
import android.Manifest;

public final class RailReminder extends BroadcastReceiver {
    public void onReceive(Context app,Intent ignored){
        show(app,"Today's challenges are ready.",2302);
    }
    static void show(Context app,String body,int id){
        if(Build.VERSION.SDK_INT>=33&&app.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)
            != PackageManager.PERMISSION_GRANTED)return;
        Intent launch=app.getPackageManager().getLaunchIntentForPackage(app.getPackageName());
        if(launch==null)return;
        NotificationManager nm=(NotificationManager)app.getSystemService(Context.NOTIFICATION_SERVICE);
        String channel=id==2302?"runner_daily":"runner_friends";
        Notification.Builder banner;
        if(Build.VERSION.SDK_INT>=26){
            nm.createNotificationChannel(new NotificationChannel(channel,
                id==2302?"Daily challenges":"Friends",NotificationManager.IMPORTANCE_DEFAULT));
            banner=new Notification.Builder(app,channel);
        }else banner=new Notification.Builder(app);
        nm.notify(id,banner.setSmallIcon(app.getApplicationInfo().icon)
            .setContentTitle("Indian Subway Runner").setContentText(body)
            .setAutoCancel(true).setContentIntent(PendingIntent.getActivity(app,id,launch,
                PendingIntent.FLAG_IMMUTABLE|PendingIntent.FLAG_UPDATE_CURRENT)).build());
    }
}
