package com.staysafe.staysafe_sos

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.IBinder
import android.os.VibrationEffect
import android.os.Vibrator
import android.telephony.SmsManager
import android.util.Log
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class StaySafeService : Service(), SensorEventListener, LocationListener {

    private lateinit var sensorManager: SensorManager
    private var accel: Sensor? = null
    private var gyro: Sensor? = null
    private lateinit var vibrator: Vibrator
    private lateinit var locationManager: LocationManager
    private lateinit var prefs: SharedPreferences

    // State
    private var isMonitoring = true
    private var isConfirming = false
    private var sosActive = false

    // Algorithm
    private var lastTapTime: Long = 0
    private var confirmationStartTime: Long = 0
    
    // Config
    private val PREFS_NAME = "FlutterSharedPreferences"
    private val KEY_CONTACTS = "flutter.saved_contacts" // Flutter SharedPrefs prefix 'flutter.'
    private val KEY_HISTORY = "flutter.sos_history" // New key for history

    companion object {
        const val CHANNEL_ID = "StaySafeChannel"
        const val TAG = "StaySafeService"
    }

    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "Service Created")
        
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        accel = sensorManager.getDefaultSensor(Sensor.TYPE_LINEAR_ACCELERATION)
        gyro = sensorManager.getDefaultSensor(Sensor.TYPE_GYROSCOPE)
        vibrator = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        locationManager = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        createNotificationChannel()
        val notification = createNotification()
        startForeground(1, notification)

        registerSensors()
    }

    private fun registerSensors() {
        accel?.let { sensorManager.registerListener(this, it, SensorManager.SENSOR_DELAY_GAME) }
        gyro?.let { sensorManager.registerListener(this, it, SensorManager.SENSOR_DELAY_GAME) }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.d(TAG, "Service Started")
        if (intent?.action == "STOP_SERVICE") {
            stopSelf()
            return START_NOT_STICKY
        }
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? {
        return null
    }

    override fun onDestroy() {
        super.onDestroy()
        sensorManager.unregisterListener(this)
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val serviceChannel = NotificationChannel(
                CHANNEL_ID,
                "Stay Safe SOS Service",
                NotificationManager.IMPORTANCE_LOW
            )
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(serviceChannel)
        }
    }

    private fun createNotification(): Notification {
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Stay Safe SOS Active")
            .setContentText("Monitoring for emergency gestures...")
            .setSmallIcon(android.R.drawable.ic_dialog_info) // Replace with app icon later
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }

    // --- Sensor Algorithm ---

    override fun onSensorChanged(event: SensorEvent?) {
        if (event == null) return
        if (sosActive) return 

        if (event.sensor.type == Sensor.TYPE_LINEAR_ACCELERATION) {
            detectTap(event)
        }
    }

    private fun detectTap(event: SensorEvent) {
        val z = event.values[2] // Z-axis (Face/Back)
        val threshold = 2.5f // m/s^2

        if (z > threshold) {
            val now = System.currentTimeMillis()
            
            // Check for Double Tap (100ms - 400ms gap)
            if (now - lastTapTime < 400 && now - lastTapTime > 100) {
                lastTapTime = 0 // Reset
                
                if (isConfirming) {
                    // If already confirming, Double Tap CANCELS
                    cancelSOS()
                } else {
                    // If idle, Double Tap STARTS
                    startConfirmation()
                }
            } else {
                // First tap registered
                lastTapTime = now
            }
        }
    }

    private fun startConfirmation() {
        Log.d(TAG, "Double tap detected! Starting confirmation.")
        isConfirming = true
        confirmationStartTime = System.currentTimeMillis()
        
        // Vibrate continuously for 10 seconds
        val duration = 10000L
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createOneShot(duration, VibrationEffect.DEFAULT_AMPLITUDE))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(duration)
        }

        // Schedule execution after 10s if not cancelled
        android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
            if (isConfirming) {
                executeSOS()
            }
        }, duration)
    }

    private fun cancelSOS() {
        Log.d(TAG, "SOS Cancelled by user.")
        isConfirming = false
        vibrator.cancel()
        logHistoryEvent(null, "Cancelled")
    }

    private fun executeSOS() {
        Log.d(TAG, "SOS EXECUTED!")
        isConfirming = false
        sosActive = true
        vibrator.cancel()

        // 1. Send Immediate Alert (Panic Message) - 5 times
        sendSMS(null, repeatCount = 5)
        logHistoryEvent(null, "Sent") // Log initial send

        // 2. Request High Accuracy Location for Follow-up
        try {
            val lastLocation = locationManager.getLastKnownLocation(LocationManager.GPS_PROVIDER)
                ?: locationManager.getLastKnownLocation(LocationManager.NETWORK_PROVIDER)
            
            if (lastLocation != null) {
                // If we have a reasonably recent location (e.g. < 5 min), send it immediately too
                if (System.currentTimeMillis() - lastLocation.time < 300000) {
                     sendSMS(lastLocation, repeatCount = 5)
                }
            }
            
            // Request fresh updates
             locationManager.requestLocationUpdates(LocationManager.GPS_PROVIDER, 0L, 0f, this)
             locationManager.requestLocationUpdates(LocationManager.NETWORK_PROVIDER, 0L, 0f, this)

        } catch (e: SecurityException) {
            Log.e(TAG, "Permission missing for location")
        }
    }

    override fun onLocationChanged(location: Location) {
        Log.d(TAG, "Location received: ${location.latitude}, ${location.longitude}")
        sendSMS(location, repeatCount = 5)
        logHistoryEvent(location, "Location Update") // Log location update
        locationManager.removeUpdates(this) 
        sosActive = false 
    }
    
    private fun sendSMS(location: Location?, repeatCount: Int) {
        val contactsString = prefs.getString(KEY_CONTACTS, "") ?: ""
        if (contactsString.isEmpty()) {
            Log.e(TAG, "No contacts found to send SOS.")
            logHistoryEvent(location, "Failed (No Contacts)")
            return
        }

        val contacts = contactsString.split(",")
        val smsManager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            getSystemService(SmsManager::class.java)
        } else {
            SmsManager.getDefault()
        }

        val message = if (location != null) {
            "SOS! I need help. Location: https://www.openstreetmap.org/?mlat=${location.latitude}&mlon=${location.longitude}"
        } else {
            "SOS! Emergency triggered. Fetching precise location..."
        }

        // Send 'repeatCount' times (e.g., 5 times)
        for (i in 1..repeatCount) {
            for (contact in contacts) {
                if (contact.isNotBlank()) {
                    try {
                        smsManager.sendTextMessage(contact.trim(), null, message, null, null)
                        Log.d(TAG, "SMS ($i/$repeatCount) sent to $contact: $message")
                    } catch (e: Exception) {
                        Log.e(TAG, "Failed to send to $contact", e)
                    }
                }
            }
        }
    }

    private fun logHistoryEvent(location: Location?, status: String) {
        try {
            val existingHistory = prefs.getString(KEY_HISTORY, "[]") ?: "[]"
            val jsonArray = JSONArray(existingHistory)

            val event = JSONObject()
            val sdf = SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.getDefault())
            event.put("timestamp", sdf.format(Date()))
            event.put("status", status)
            
            if (location != null) {
                event.put("lat", location.latitude)
                event.put("lon", location.longitude)
                event.put("map_url", "https://www.openstreetmap.org/?mlat=${location.latitude}&mlon=${location.longitude}")
            } else {
                event.put("lat", 0.0)
                event.put("lon", 0.0)
                event.put("map_url", "")
            }

            jsonArray.put(event)
            
            prefs.edit().putString(KEY_HISTORY, jsonArray.toString()).apply()
            Log.d(TAG, "Logged History Event: $status")

        } catch (e: Exception) {
            Log.e(TAG, "Error logging history", e)
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
    override fun onProviderEnabled(provider: String) {}
    override fun onProviderDisabled(provider: String) {}
}
