package online.inzy.rail;

import com.google.firebase.messaging.FirebaseMessagingService;
import com.google.firebase.messaging.RemoteMessage;

public final class RailMessaging extends FirebaseMessagingService {
    @Override public void onMessageReceived(RemoteMessage message) {
        if(!getSharedPreferences("rail",0).getBoolean("alerts",false))return;
        String body=message.getData().get("body");
        if(body!=null&&!body.isEmpty()&&body.length()<=150)RailReminder.show(this,body,2303);
    }
}
