package diag.host;

import android.content.*;

/** 塞住系統的背景廣播佇列：後面的廣播（含小工具更新）要等它，重現 Redmi 的延後送達。 */
public class Slow extends BroadcastReceiver {
  @Override public void onReceive(Context c, Intent i) {
    try { Thread.sleep(50000); } catch (InterruptedException e) { }
  }
}
