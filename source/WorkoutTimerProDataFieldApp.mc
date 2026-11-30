import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class WorkoutTimerProDataFieldSettings {

    var defaultTag as String = "TIMER";
    var openLapTag as String = "OPEN LAP";
    var phoneAlertTag as String = "PHONE";
    var workoutAlertReadyTag as String = "READY";
    var workoutRedAlertSetTag as String = "SET";
    var workoutRedAlertGoTag as String = "GO";
    var workoutAlertThreshold as Number = 40;
    var workoutRedAlertThreshold as Number = 15;
    var openLapDisplayInSeconds as Number = 5;
    var allowedOffCourseDistance as Number = 100;
    var minDistanceToActivate as Number = 200;
    var expandExtraFields as Boolean = false;

    function initialize() {
        reload();
    }

    function reload() as Void {
        defaultTag = readString("DefaultTag", "TIMER");
        openLapTag = readString("OpenLapTag", "OPEN LAP");
        phoneAlertTag = readString("PhoneAlertTag", "PHONE");
        workoutAlertReadyTag = readString("WorkoutAlertReadyTag", "READY");
        workoutRedAlertSetTag = readString("WorkoutRedAlertSetTag", "SET");
        workoutRedAlertGoTag = readString("WorkoutRedAlertGoTag", "GO");

        workoutAlertThreshold = readNumber("WorkoutAlertTheshold", 40);
        workoutRedAlertThreshold = readNumber("WorkoutRedAlertTheshold", 15);
        openLapDisplayInSeconds = readNumber("OpenLapDisplayInSeconds", 5);
        allowedOffCourseDistance = readNumber("AllowedOffCourseDistance", 100);
        minDistanceToActivate = readNumber("MinDistanceToActivate", 200);
        expandExtraFields = readBoolean("ExpandExtraFields", false);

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
