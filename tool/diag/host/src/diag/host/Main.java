package diag.host;

import android.app.Activity;
import android.appwidget.*;
import android.content.*;
import android.os.Bundle;
import android.util.Log;
import android.widget.LinearLayout;

/** 驗收用桌面：--ez readd true＝刪掉舊小工具、重新加入；沒有＝重開桌面、沿用同一個。 */
public class Main extends Activity {
  @Override protected void onCreate(Bundle b) {
    super.onCreate(b);
    AppWidgetHost host = new AppWidgetHost(this, 77);
    host.startListening();
    AppWidgetManager mgr = AppWidgetManager.getInstance(this);
    SharedPreferences sp = getSharedPreferences("h", 0);
    int id = sp.getInt("id", -1);
    if (id < 0 || getIntent().getBooleanExtra("readd", false)) {
      if (id >= 0) host.deleteAppWidgetId(id);
      id = host.allocateAppWidgetId();
      boolean ok = mgr.bindAppWidgetIdIfAllowed(id, new ComponentName(getIntent().getStringExtra("pkg"), "com.lclab.chineseaudio.WordWidgetProvider"));
      Log.i("DIAGHOST", "bind " + id + " " + ok);
      sp.edit().putInt("id", id).commit();
    }
    LinearLayout root = new LinearLayout(this);
    root.setOrientation(LinearLayout.VERTICAL);
    AppWidgetProviderInfo info = mgr.getAppWidgetInfo(id);
    if (info != null) {
      AppWidgetHostView v = host.createView(getApplicationContext(), id, info);
      v.setAppWidget(id, info);
      root.addView(v, new LinearLayout.LayoutParams(1000, 500));
    }
    setContentView(root);
  }
}
