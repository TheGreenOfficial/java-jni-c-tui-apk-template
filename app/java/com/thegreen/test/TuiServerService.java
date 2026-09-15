package com.thegreen.test;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.Service;
import android.content.Intent;
import android.os.Build;
import android.os.IBinder;
import android.util.Log;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.io.PrintWriter;
import java.net.InetAddress;
import java.net.ServerSocket;
import java.net.Socket;

public class TuiServerService extends Service implements Runnable {

    private static final String TAG = "TuiServer";
    private static final int PORT = 8888;
    private static final String CHANNEL_ID = "tui_server_channel";
    private static final int NOTIFICATION_ID = 1;

    static {
        System.loadLibrary("native");
    }

    public native String do_shi();

    private ServerSocket serverSocket;
    private volatile boolean running = true;
    private volatile boolean clientConnected = false;

    @Override
    public void onCreate() {
        super.onCreate();
        startForegroundNotification();
        new Thread(this).start();
        new Thread(new Heartbeat(this)).start();
    }

    private void startForegroundNotification() {
        if (Build.VERSION.SDK_INT >= 26) {
            NotificationChannel channel = new NotificationChannel(
                    CHANNEL_ID, "TUI Server", NotificationManager.IMPORTANCE_LOW);
            NotificationManager nm = getSystemService(NotificationManager.class);
            nm.createNotificationChannel(channel);

            Notification notification = new Notification.Builder(this, CHANNEL_ID)
                    .setContentTitle("TheGreen TUI")
                    .setContentText("Listening on port " + PORT)
                    .setSmallIcon(android.R.drawable.stat_sys_download)
                    .build();

            startForeground(NOTIFICATION_ID, notification);
        }
    }

    @Override
    public void run() {
        runServer();
    }

    private void runServer() {
        try {
            serverSocket = new ServerSocket(PORT, 50, InetAddress.getByName("127.0.0.1"));
            Log.i(TAG, "Listening on 127.0.0.1:" + PORT);

            while (running) {
                Socket client = serverSocket.accept();
                Log.i(TAG, "Client connected");
                clientConnected = true;
                handleClient(client);
                clientConnected = false;
                Log.i(TAG, "Client disconnected, waiting again");
            }
        } catch (IOException e) {
            Log.e(TAG, "Server error", e);
        }
    }

    private void handleClient(Socket client) {
        BufferedReader in = null;
        PrintWriter out = null;
        try {
            in = new BufferedReader(new InputStreamReader(client.getInputStream()));
            out = new PrintWriter(client.getOutputStream(), true);

            out.println("== TheGreen TUI ==");

            while (true) {
                out.println();
                out.println("0) Exit");
                out.println("1) unlimited coin");
                out.print("> ");
                out.flush();

                String line = in.readLine();
                if (line == null) break;
                line = line.trim();

                if (line.equals("1")) {
                    out.println("executing..");
                    String result = do_shi();
                    out.println("native:" + result);
                } else if (line.equals("0")) {
                    out.println("Bye.");
                    break;
                } else {
                    out.println("Invalid option.");
                }
            }
        } catch (IOException e) {
            Log.e(TAG, "Client handling error", e);
        } finally {
            try { if (in != null) in.close(); } catch (IOException ignored) {}
            if (out != null) out.close();
            try { client.close(); } catch (IOException ignored) {}
        }
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }

    @Override
    public void onDestroy() {
        running = false;
        try {
            if (serverSocket != null) serverSocket.close();
        } catch (IOException ignored) {}
        super.onDestroy();
    }

    private static class Heartbeat implements Runnable {
        private final TuiServerService owner;

        Heartbeat(TuiServerService owner) {
            this.owner = owner;
        }

        @Override
        public void run() {
            while (owner.running) {
                if (!owner.clientConnected) {
                    Log.i(TAG, "Waiting for connection on port " + PORT + "... connect via: nc 127.0.0.1 " + PORT);
                }
                try {
                    Thread.sleep(1000);
                } catch (InterruptedException e) {
                    break;
                }
            }
        }
    }
}