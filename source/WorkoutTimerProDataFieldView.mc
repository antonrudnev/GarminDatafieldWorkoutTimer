import Toybox.Activity;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class WorkoutTimerProDataFieldView extends WatchUi.DataField {

    hidden var mSettings as WorkoutTimerProDataFieldSettings;
    hidden var mActivityState as Number = DEFAULT;
    hidden var mActivityTimer as Number = 0;
    hidden var mActivityDistance as Float = 0.0;
    hidden var mWorkoutStepTimer as Number = 0;
    hidden var mWorkoutPrevStepCompleteTime as Number = 0;
    hidden var mDistanceToComplete as Float = 0.0;
    hidden var mDistanceToDestination as Float = 0.0;
    hidden var mTimeToDestination as Number = 0;
    hidden var mCourseComplete as Boolean = false;
    hidden var mInitialCourseDistance as Float = 0.0;
    hidden var mMinDistanceToDestination as Float = -1.0;
    hidden var mSmoothedGapSpeed as Float = 0.0;
    hidden var mTotalGapDistance as Float = 0.0;
    hidden var mTotalActiveTimeSec as Number = 0;
    hidden var mLastTimerSec as Number = 0;
    hidden var mAltBufferDist as Array<Float> = new Array<Float>[15];
    hidden var mAltBufferElev as Array<Float> = new Array<Float>[15];
    hidden var mAltBufferIndex as Number = 0;
    hidden var mAltBufferCount as Number = 0;

    function initialize(settings as WorkoutTimerProDataFieldSettings) {
        DataField.initialize();
        mSettings = settings;
        resetState();
    }

    function resetState() as Void {
        mInitialCourseDistance = 0.0;
        mMinDistanceToDestination = -1.0;
        mSmoothedGapSpeed = 0.0;
        mTotalGapDistance = 0.0;
        mTotalActiveTimeSec = 0;
        mLastTimerSec = 0;
        mAltBufferDist = new Array<Float>[15];
        mAltBufferElev = new Array<Float>[15];
        mAltBufferIndex = 0;
        mAltBufferCount = 0;
        mWorkoutPrevStepCompleteTime = 0;
        mCourseComplete = false;
    }

    // Set your layout here. Anytime the size of obscurity of
    // the draw context is changed this will be called.
    function onLayout(dc as Dc) as Void {
        View.setLayout(Rez.Layouts.MainLayout(dc));
        var drawable = View.findDrawableById("TimerGauge");
        if (drawable instanceof TimerGauge) {
            var alignments = computeAlignments(dc);
            drawable.setSettings(mSettings);
            drawable.setAlignments(
                alignments[0],
                alignments[1],
                alignments[2],
                alignments[3],
                alignments[4],
                alignments[5],
                alignments[6],
                alignments[7],
                alignments[8]
            );
        }
    }

    function applySettings(settings as WorkoutTimerProDataFieldSettings) as Void {
        mSettings = settings;
        var drawable = View.findDrawableById("TimerGauge");
        if (drawable instanceof TimerGauge) {
            drawable.setSettings(settings);
        }
    }

    // The given info object contains all the current workout information.
    // Calculate a value and save it locally in this method.
    // Note that compute() and onUpdate() are asynchronous, and there is no
    // guarantee that compute() will be called before onUpdate().
    function compute(info as Activity.Info) as Void {
        var timerTime = info.timerTime;
        if (timerTime != null && (timerTime / 1000).toNumber() < mLastTimerSec) {
            resetState();
        }
        if (mSettings.demoMode) {
            var clockSeconds = System.getClockTime().sec;
            var phase = (clockSeconds % 30) / 5;
            mActivityState = DEFAULT;
            mActivityTimer = 0;
            mActivityDistance = 0.0;
            mWorkoutStepTimer = 0;
            mDistanceToComplete = 0.0;
            mDistanceToDestination = 0.0;
            mTimeToDestination = 0;

            if (phase == 0) {
                mActivityTimer = 125;
            } else if (phase == 1) {
                mActivityState = DISTANCE;
                mActivityTimer = 1542;
                mActivityDistance = 4250.0;
            } else if (phase == 2) {
                mActivityState = DISTANCE | NAVIGATION;
                mActivityTimer = 4530;
                mActivityDistance = 7500.0;
                mDistanceToDestination = 1850.0;
                mTimeToDestination = 540;
            } else if (phase == 3) {
                mActivityState = DISTANCE | WORKOUT;
                mWorkoutStepTimer = 95;
                mActivityTimer = 4530;
                mDistanceToComplete = 380.0;
                mActivityDistance = 5000.0;
            } else if (phase == 4) {
                mActivityTimer = 1542;
                mActivityDistance = 5000.0;
                if ((clockSeconds % 5) < 2) {
                    mActivityState = WORKOUT | WORKOUT_ALERT;
                    mWorkoutStepTimer = 25;
                } else {
                    mActivityState = WORKOUT | WORKOUT_ALERT | WORKOUT_ALERT_RED;
                    mWorkoutStepTimer = 8;
                }
            } else if (phase == 5) {
                mActivityState = WORKOUT | WORKOUT_OPEN_LAP;
                mWorkoutStepTimer = 45;
                mActivityTimer = 2100;
            }
            return;
        }

        mDistanceToComplete = 0.0;
        mDistanceToDestination = 0.0;
        mTimeToDestination = 0;
        mWorkoutStepTimer = 0;
        mActivityState = DEFAULT;
        var elapsedDistance = info.elapsedDistance;
        if (timerTime != null && elapsedDistance != null) {
            mActivityTimer = (timerTime / 1000).toNumber();
            mActivityDistance = elapsedDistance;
            var deltaSec = mActivityTimer - mLastTimerSec;
            if (deltaSec > 0) {
                mLastTimerSec = mActivityTimer;
            }
            var currentAltitude = info.altitude;
            if (currentAltitude != null) {
                var shouldRecordAltitude = mAltBufferCount == 0;
                if (!shouldRecordAltitude) {
                    var lastAltitudeIndex = (mAltBufferIndex + 14) % 15;
                    var lastRecordedDistance = mAltBufferDist[lastAltitudeIndex];
                    shouldRecordAltitude = lastRecordedDistance == null
                        || elapsedDistance - lastRecordedDistance >= 1.0;
                }
                if (shouldRecordAltitude) {
                    mAltBufferDist[mAltBufferIndex] = elapsedDistance;
                    mAltBufferElev[mAltBufferIndex] = currentAltitude;
                    mAltBufferIndex = (mAltBufferIndex + 1) % 15;
                    if (mAltBufferCount < 15) {
                        mAltBufferCount += 1;
                    }
                }
            }

            var grade = 0.0;
            if (mSettings.gapTerrainProfile != 0
                    && mAltBufferCount > 0
                    && currentAltitude != null) {
                var oldestAltitudeIndex =
                    (mAltBufferCount < 15) ? 0 : mAltBufferIndex;
                for (var i = 0; i < mAltBufferCount; i += 1) {
                    var bufferIndex = (oldestAltitudeIndex + i) % 15;
                    var oldDistance = mAltBufferDist[bufferIndex];
                    var oldAltitude = mAltBufferElev[bufferIndex];
                    if (oldDistance != null && oldAltitude != null) {
                        var distanceFromOldPoint = elapsedDistance - oldDistance;
                        if (distanceFromOldPoint >= 15.0) {
                            grade = (currentAltitude - oldAltitude) / distanceFromOldPoint;
                            if (grade < -0.30) {
                                grade = -0.30;
                            } else if (grade > 0.30) {
                                grade = 0.30;
                            }
                            break;
                        }
                    }
                }
            }

            var currentSpeed = info.currentSpeed;
            if (currentSpeed != null && currentSpeed > 0.5) {
                var gapSpeed = currentSpeed;
                if (mSettings.gapTerrainProfile != 0) {
                    if (grade >= 0.0) {
                        gapSpeed =
                            currentSpeed * (1.0 + mSettings.gapUphillFactor * grade);
                    } else {
                        gapSpeed =
                            currentSpeed * (1.0 + mSettings.gapDownhillFactor * grade);
                    }
                }
                mSmoothedGapSpeed = (mSmoothedGapSpeed <= 0.0)
                    ? gapSpeed
                    : (0.25 * gapSpeed + 0.75 * mSmoothedGapSpeed);
                if (deltaSec > 0 && deltaSec <= 5) {
                    mTotalGapDistance += gapSpeed * deltaSec;
                    mTotalActiveTimeSec += deltaSec;
                }
            }

            if (mActivityDistance >= mSettings.minDistanceToActivate) {
                mActivityState = DISTANCE;
                mDistanceToDestination = 0.0;
                mTimeToDestination = 0;
                if (info has :distanceToDestination && info has :offCourseDistance) {
                    var destinationDistance = info.distanceToDestination;
                    var offCourseDistance = info.offCourseDistance;
                    var navigationAverageSpeed = info.averageSpeed;
                    if (destinationDistance != null
                            && offCourseDistance != null
                            && destinationDistance > 0
                            && offCourseDistance < mSettings.allowedOffCourseDistance
                            && !mCourseComplete) {
                        mActivityState = mActivityState | NAVIGATION;
                        if (mInitialCourseDistance <= 0.0
                                || destinationDistance > mInitialCourseDistance + 100.0) {
                            mInitialCourseDistance = destinationDistance;
                            mMinDistanceToDestination = -1.0;
                        }
                        if (mMinDistanceToDestination < 0.0
                                || destinationDistance < mMinDistanceToDestination) {
                            mMinDistanceToDestination = destinationDistance;
                        }
                        var p = (mInitialCourseDistance > 0.0)
                            ? (1.0 - (destinationDistance / mInitialCourseDistance))
                            : 0.0;
                        if (p < 0.0) {
                            p = 0.0;
                        } else if (p > 1.0) {
                            p = 1.0;
                        }
                        var avgGapSpeed = (mTotalActiveTimeSec > 0)
                            ? (mTotalGapDistance / mTotalActiveTimeSec.toFloat())
                            : mSmoothedGapSpeed;
                        var effectiveSpeed =
                            p * mSmoothedGapSpeed + (1.0 - p) * avgGapSpeed;
                        mDistanceToDestination = destinationDistance;
                        if (effectiveSpeed > 0.5) {
                            mTimeToDestination =
                                (mDistanceToDestination / effectiveSpeed).toNumber();
                        } else if (navigationAverageSpeed != null
                                && navigationAverageSpeed > 0.5) {
                            mTimeToDestination =
                                (mDistanceToDestination / navigationAverageSpeed).toNumber();
                        }
                        if (destinationDistance < 50.0
                                || (mMinDistanceToDestination >= 0.0
                                    && mMinDistanceToDestination < 80.0
                                    && destinationDistance > mMinDistanceToDestination + 15.0)) {
                            mCourseComplete = true;
                        }
                    }
                }
            }
            var workoutStepInfo = getCurrentWorkoutStepInfo();
            if (workoutStepInfo != null) {
                mActivityState = mActivityState | WORKOUT;
                var workoutStep = workoutStepInfo.step;
                if (workoutStep instanceof Activity.WorkoutIntervalStep) {
                    workoutStep = workoutStep.activeStep;
                }
                mWorkoutStepTimer = mActivityTimer - mWorkoutPrevStepCompleteTime;
                if (workoutStep.durationType == Activity.WORKOUT_STEP_DURATION_TIME) {
                    var nextStepInfo = getNextWorkoutStepInfo();
                    var hasNextStep = (nextStepInfo != null && nextStepInfo != workoutStepInfo)
                        || (workoutStepInfo.step instanceof Activity.WorkoutIntervalStep);
                    if (workoutStep.durationValue != null) {
                        mWorkoutStepTimer = (workoutStep.durationValue - mWorkoutStepTimer).toNumber();
                        if (mWorkoutStepTimer < 0) {
                            mWorkoutStepTimer = 0;
                        }
                        var workoutAverageSpeed = info.averageSpeed;
                        if (workoutAverageSpeed != null) {
                            mDistanceToComplete = mWorkoutStepTimer * workoutAverageSpeed;
                        }
                        if (hasNextStep && mWorkoutStepTimer < mSettings.workoutAlertThreshold) {
                            mActivityState = mActivityState | WORKOUT_ALERT;
                        }
                        if (hasNextStep && mWorkoutStepTimer < mSettings.workoutRedAlertThreshold) {
                            mActivityState = mActivityState | WORKOUT_ALERT_RED;
                        }
                    }
                } else if (workoutStep.durationType == Activity.WORKOUT_STEP_DURATION_OPEN) {
                    mActivityState = mActivityState | WORKOUT_OPEN_LAP;
                }
            }
        }
    }

    function getCurrentWorkoutStepInfo() as Activity.WorkoutStepInfo? {
        try {
            return Activity.getCurrentWorkoutStep();
        } catch (ex instanceof Lang.OperationNotAllowedException) {
            return null;
        }
    }

    function getNextWorkoutStepInfo() as Activity.WorkoutStepInfo? {
        try {
            return Activity.getNextWorkoutStep();
        } catch (ex instanceof Lang.OperationNotAllowedException) {
            return null;
        }
    }

    // Display the value you computed here. This will be called
    // once a second when the data field is visible.
    function onUpdate(dc as Dc) as Void {
        var drawable = View.findDrawableById("TimerGauge");
        if (drawable instanceof TimerGauge) {
            var timerGauge = drawable as TimerGauge;
            timerGauge.setBackground(getBackgroundColor() as ColorValue);
            if ((mActivityState & WORKOUT) != 0) {
                timerGauge.setValues(
                    formatTime(
                        mWorkoutStepTimer,
                        (mActivityState & WORKOUT_ALERT) != 0 || (mActivityState & WORKOUT_ALERT_RED) != 0
                    ),
                    formatTime(mActivityTimer, false),
                    (mActivityState & NAVIGATION) != 0
                        ? formatTime(mTimeToDestination, false)
                        : formatDistance(mDistanceToComplete),
                    formatDistance(mActivityDistance),
                    mActivityState
                );
            } else if ((mActivityState & NAVIGATION) != 0) {
                timerGauge.setValues(
                    formatTime(mActivityTimer, false),
                    formatTime(mTimeToDestination, false),
                    formatDistance(mDistanceToDestination),
                    formatDistance(mActivityDistance),
                    mActivityState
                );
            } else {
                var clockTime = System.getClockTime();
                timerGauge.setValues(
                    formatTime(mActivityTimer, false),
                    formatDistance(mActivityDistance),
                    format("$1$:$2$", [clockTime.hour.format("%02d"), clockTime.min.format("%02d")]),
                    null,
                    mActivityState
                );
            }
        }
        View.onUpdate(dc);
    }

    function onTimerReset() as Void {
        resetState();
    }

    function onWorkoutStepComplete() as Void {
        var activityInfo = Activity.getActivityInfo();
        if (activityInfo != null) {
            var timerTime = activityInfo.timerTime;
            if (timerTime != null) {
                mWorkoutPrevStepCompleteTime = (timerTime / 1000).toNumber();
            }
        }
    }

    function formatTime(seconds as Number, secOnly as Boolean) as String {
        var hrs = seconds / 3600;
        var mins = (seconds % 3600) / 60;
        var secs = seconds % 60;
        if (hrs > 0) {
            return format("$1$:$2$:$3$", [hrs.format("%1d"), mins.format("%02d"), secs.format("%02d")]);
        } else if (mins > 0 || !secOnly) {
            return format("$1$:$2$", [mins.format("%1d"), secs.format("%02d")]);
        } else {
            return format("$1$", [secs.format("%1d")]);
        }
    }

    function formatDistance(meters as Float) as String {
        if (meters < 1000 ) {
            return (meters.toNumber() / 10 * 10).format("%1d") + " m";
        } else {
            if ((meters / 100).toNumber() % 10 == 0) {
                return (meters / 1000).toNumber() + " KM";
            } else {
                return (meters / 1000).format("%.1f") + " K";
            }
        }
    }

    function getEffectiveFontHeight(dc as Dc, font as FontType) as Number {
        if (font == Graphics.FONT_NUMBER_THAI_HOT
                || font == Graphics.FONT_NUMBER_HOT
                || font == Graphics.FONT_NUMBER_MEDIUM
                || font == Graphics.FONT_NUMBER_MILD) {
            return (dc.getFontHeight(font) * 0.70).toNumber();
        } else if (font == Graphics.FONT_LARGE
                || font == Graphics.FONT_MEDIUM
                || font == Graphics.FONT_SMALL
                || font == Graphics.FONT_TINY
                || font == Graphics.FONT_XTINY) {
            return (dc.getFontHeight(font) * 0.80).toNumber();
        }
        return dc.getFontHeight(font);
    }

    function computeAlignments(dc as Dc) as [FontType, FontType, Number, Number, Number, Number, Number, Number, Boolean] {
        var fontPrimary = Graphics.FONT_NUMBER_THAI_HOT;
        var fontSecondary = Graphics.FONT_MEDIUM;
        var screenHeight = dc.getHeight();
        var obscurityFlags = DataField.getObscurityFlags();
        var topPadding = ((obscurityFlags & OBSCURE_TOP) != 0
                && (obscurityFlags & OBSCURE_BOTTOM) == 0) ? 8 : 0;
        var bottomPadding = ((obscurityFlags & OBSCURE_BOTTOM) != 0
                && (obscurityFlags & OBSCURE_TOP) == 0) ? 8 : 0;
        var availableHeight = screenHeight - topPadding - bottomPadding;
        var height1 = getEffectiveFontHeight(dc, fontSecondary);
        var height2 = getEffectiveFontHeight(dc, fontPrimary);
        var primarySteps = 0;
        while (height1 + height2 + 4 > availableHeight) {
            var smallerPrimaryForHeight = getSmallerFont(fontPrimary);
            var smallerSecondaryForHeight = getSmallerFont(fontSecondary);
            if (smallerPrimaryForHeight != fontPrimary
                    && (primarySteps < 2 || smallerSecondaryForHeight == fontSecondary)) {
                fontPrimary = smallerPrimaryForHeight;
                primarySteps += 1;
            } else if (smallerSecondaryForHeight != fontSecondary) {
                fontSecondary = smallerSecondaryForHeight;
                primarySteps = 0;
            } else if (smallerPrimaryForHeight != fontPrimary) {
                fontPrimary = smallerPrimaryForHeight;
                primarySteps += 1;
            } else
            {
                break;
            }
            height1 = getEffectiveFontHeight(dc, fontSecondary);
            height2 = getEffectiveFontHeight(dc, fontPrimary);
            while (height1 > height2 && getSmallerFont(fontSecondary) != fontSecondary) {
                fontSecondary = getSmallerFont(fontSecondary);
                height1 = getEffectiveFontHeight(dc, fontSecondary);
            }
        }
        var screenWidth = dc.getWidth();
        var obscuresLeft = (obscurityFlags & OBSCURE_LEFT) != 0;
        var obscuresRight = (obscurityFlags & OBSCURE_RIGHT) != 0;
        var obscuresTopOrBottom = (obscurityFlags & (OBSCURE_TOP | OBSCURE_BOTTOM)) != 0;
        var xShift = 0;
        var horizontalMargin = 0;
        if (obscuresLeft || obscuresRight) {
            horizontalMargin = dc.getTextWidthInPixels("0", fontSecondary);
            if (obscuresLeft && !obscuresRight) {
                xShift = horizontalMargin / 2;
            } else if (obscuresRight && !obscuresLeft) {
                xShift = -horizontalMargin / 2;
            }
        } else if (obscuresTopOrBottom) {
            horizontalMargin = (screenWidth * 0.05).toNumber();
        }
        var y1 = 0;
        var y2 = 0;
        var expandable = true;
        if (topPadding > 0) {
            y1 = topPadding + (availableHeight - height1 - height2 - 4) / 2 + 2;
            y2 = y1 + height1 + 4;
            expandable = false;
        } else if (bottomPadding > 0) {
            y2 = topPadding + (availableHeight - height1 - height2 - 4) / 2 + 2;
            y1 = y2 + height2 + 4;
            expandable = false;
        } else {
            y1 = topPadding + (availableHeight - height1 - height2 - 4) / 2 + 2;
            y2 = y1 + height1 + 4;
        }
        return [fontPrimary, fontSecondary, height1, height2, y1, y2, xShift, horizontalMargin, expandable];
    }

    function getSmallerFont(font as FontType) as FontType {
        if (font == Graphics.FONT_NUMBER_THAI_HOT) {
            return Graphics.FONT_NUMBER_HOT;
        } else if (font == Graphics.FONT_NUMBER_HOT) {
            return Graphics.FONT_NUMBER_MEDIUM;
        } else if (font == Graphics.FONT_NUMBER_MEDIUM) {
            return Graphics.FONT_NUMBER_MILD;
        } else if (font == Graphics.FONT_NUMBER_MILD) {
            return Graphics.FONT_LARGE;
        } else if (font == Graphics.FONT_LARGE) {
            return Graphics.FONT_MEDIUM;
        } else if (font == Graphics.FONT_MEDIUM) {
            return Graphics.FONT_SMALL;
        } else if (font == Graphics.FONT_SMALL) {
            return Graphics.FONT_TINY;
        } else if (font == Graphics.FONT_TINY) {
            return Graphics.FONT_XTINY;
        }
        return Graphics.FONT_XTINY;
    }

}