import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class WorkoutTimerProDataFieldSettings {

    var defaultTag as String = "TIMER";
    var openLapTag as String = "OPEN LAP";
    var workoutAlertReadyTag as String = "READY";
    var workoutRedAlertSetTag as String = "SET";
    var workoutRedAlertGoTag as String = "GO";
    var workoutAlertThreshold as Number = 40;
    var workoutRedAlertThreshold as Number = 15;
    var openLapDisplayInSeconds as Number = 5;
    var allowedOffCourseDistance as Number = 100;
    var minDistanceToActivate as Number = 200;
    var expandExtraFields as Boolean = false;
    var demoMode as Boolean = false;
    var gapTerrainProfile as Number = 1;
    var gapUphillFactor as Float = 3.5;
    var gapDownhillFactor as Float = 1.8;

    function initialize() {
        reload();
    }

    function reload() as Void {
        defaultTag = readString("DefaultTag", "TIMER");
        openLapTag = readString("OpenLapTag", "OPEN LAP");
        workoutAlertReadyTag = readString("WorkoutAlertReadyTag", "READY");
        workoutRedAlertSetTag = readString("WorkoutRedAlertSetTag", "SET");
        workoutRedAlertGoTag = readString("WorkoutRedAlertGoTag", "GO");

        workoutAlertThreshold = readNumber("WorkoutAlertThreshold", 40);
        workoutRedAlertThreshold = readNumber("WorkoutRedAlertThreshold", 15);
        openLapDisplayInSeconds = readNumber("OpenLapDisplayInSeconds", 5);
        allowedOffCourseDistance = readNumber("AllowedOffCourseDistance", 100);
        minDistanceToActivate = readNumber("MinDistanceToActivate", 200);
        expandExtraFields = readBoolean("ExpandExtraFields", false);
        demoMode = readBoolean("DemoMode", false);
        gapTerrainProfile = readNumber("GapTerrainProfile", 1);
        var customUphill = readNumber("GapCustomUphill", 35);
        var customDownhill = readNumber("GapCustomDownhill", 18);

        if (gapTerrainProfile < 0 || gapTerrainProfile > 4) {
            gapTerrainProfile = 1;
        }
        if (customUphill < 0) {
            customUphill = 0;
        } else if (customUphill > 100) {
            customUphill = 100;
        }
        if (customDownhill < 0) {
            customDownhill = 0;
        } else if (customDownhill > 50) {
            customDownhill = 50;
        }

        if (gapTerrainProfile == 0) {
            gapUphillFactor = 0.0;
            gapDownhillFactor = 0.0;
        } else if (gapTerrainProfile == 1) {
            gapUphillFactor = 3.5;
            gapDownhillFactor = 1.8;
        } else if (gapTerrainProfile == 2) {
            gapUphillFactor = 4.0;
            gapDownhillFactor = 1.5;
        } else if (gapTerrainProfile == 3) {
            gapUphillFactor = 4.6;
            gapDownhillFactor = 0.8;
        } else {
            gapUphillFactor = customUphill / 10.0;
            gapDownhillFactor = customDownhill / 10.0;
        }

        if (workoutAlertThreshold < 0) {
            workoutAlertThreshold = 40;
        }
        if (workoutRedAlertThreshold < 0) {
            workoutRedAlertThreshold = 15;
        }
        if (openLapDisplayInSeconds < 1) {
            openLapDisplayInSeconds = 1;
        }
        if (allowedOffCourseDistance < 0) {
            allowedOffCourseDistance = 100;
        }
        if (minDistanceToActivate < 0) {
            minDistanceToActivate = 200;
        }
    }

    function readString(key as String, fallback as String) as String {
        var value = Properties.getValue(key);
        if (value instanceof String) {
            return value as String;
        }
        return fallback;
    }

    function readNumber(key as String, fallback as Number) as Number {
        var value = Properties.getValue(key);
        if (value instanceof Number) {
            return value as Number;
        }
        return fallback;
    }

    function readBoolean(key as String, fallback as Boolean) as Boolean {
        var value = Properties.getValue(key);
        if (value instanceof Boolean) {
            return value as Boolean;
        }
        return fallback;
    }
}

class WorkoutTimerProDataFieldApp extends Application.AppBase {

    hidden var mSettings as WorkoutTimerProDataFieldSettings? = null;
    hidden var mView as WorkoutTimerProDataFieldView? = null;

    function initialize() {
        AppBase.initialize();
        mSettings = new WorkoutTimerProDataFieldSettings();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
    }

    function onSettingsChanged() as Void {
        if (mSettings == null) {
            mSettings = new WorkoutTimerProDataFieldSettings();
        }

        var settings = mSettings as WorkoutTimerProDataFieldSettings;
        settings.reload();

        if (mView != null) {
            (mView as WorkoutTimerProDataFieldView).applySettings(settings);
            WatchUi.requestUpdate();
        }
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        if (mSettings == null) {
            mSettings = new WorkoutTimerProDataFieldSettings();
        }

        var view = new WorkoutTimerProDataFieldView(mSettings as WorkoutTimerProDataFieldSettings);
        mView = view;
        return [view];
    }
}

function getApp() as WorkoutTimerProDataFieldApp {
    return Application.getApp() as WorkoutTimerProDataFieldApp;
}
