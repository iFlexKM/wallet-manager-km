package com.kamlesh.walletmanager;

import android.os.Bundle;
import android.view.WindowManager;
import io.flutter.embedding.android.FlutterFragmentActivity;

public class MainActivity extends FlutterFragmentActivity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        // Hide balances and screen contents in Recent Apps and block screenshots.
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);
    }
}
