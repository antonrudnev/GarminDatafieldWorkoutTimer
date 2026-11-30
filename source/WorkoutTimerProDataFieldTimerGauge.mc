import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

enum ActivityState {
    DEFAULT             = 1,
    DISTANCE            = 2,
    NAVIGATION          = 4,
    WORKOUT             = 8,
    WORKOUT_ALERT       = 16,
    WORKOUT_ALERT_RED   = 32,
    WORKOUT_OPEN_LAP    = 64
}

class TimerGauge extends WatchUi.Drawable {

    hidden var mTextColor as ColorValue = Graphics.COLOR_WHITE;
    hidden var mBorderColor as ColorValue = Graphics.COLOR_BLUE;
    hidden var mGaugeColor as ColorValue = Graphics.COLOR_DK_BLUE;

    hidden var mBackground as ColorValue = Graphics.COLOR_BLACK;
    hidden var mForeground as ColorValue = Graphics.COLOR_WHITE;

    hidden var mBaseFontPrimary as FontType = Graphics.FONT_NUMBER_THAI_HOT;
    hidden var mBaseFontSecondary as FontType = Graphics.FONT_SMALL;
    hidden var mFontPrimary as FontType = Graphics.FONT_NUMBER_THAI_HOT;
    hidden var mFontSecondary as FontType = Graphics.FONT_SMALL;

    hidden var mTextPrimary as String = "--:--";
    hidden var mTextSecondary as String = "TIMER";
    hidden var mTextExtra1 as String? = null;
    hidden var mTextExtra2 as String? = null;
    hidden var mState as Number = DEFAULT;

    hidden var mBaseHeight1 as Number = 0;
    hidden var mBaseHeight2 as Number = 0;
    hidden var mBaseY1 as Number = 0;
    hidden var mBaseY2 as Number = 0;

    hidden var mHeight1 as Number = 0;
    hidden var mHeight2 as Number = 0;
    hidden var mY1 as Number = 0;
    hidden var mY2 as Number = 0;
    hidden var mXShift as Number = 0;
    hidden var mExpandable as Boolean = false;
    hidden var mIsExpanded as Boolean = false;

    hidden var mDefaultTag as String = "TIMER";
    hidden var mOpenLapTag as String = "OPEN LAP";
    hidden var mWorkoutAlertReadyTag as String = "READY";
    hidden var mWorkoutRedAlertSetTag as String = "SET";
    hidden var mWorkoutRedAlertGoTag as String = "GO";
    hidden var mOpenLapDisplayInSeconds as Number = 5;

    function initialize() {
        Drawable.initialize({:identifier => "TimerGauge"});
        updateStyle();
    }

    function setSettings(settings as WorkoutTimerProDataFieldSettings) as Void {
        mDefaultTag = settings.defaultTag;
        mOpenLapTag = settings.openLapTag;
        mWorkoutAlertReadyTag = settings.workoutAlertReadyTag;
        mWorkoutRedAlertSetTag = settings.workoutRedAlertSetTag;
        mWorkoutRedAlertGoTag = settings.workoutRedAlertGoTag;
        mOpenLapDisplayInSeconds = settings.openLapDisplayInSeconds;
        if (mOpenLapDisplayInSeconds < 1) {
            mOpenLapDisplayInSeconds = 1;
        }
        updateStyle();
    }

    function setBackground(background as ColorValue) as Void {
        mBackground = background;
        if (mBackground == Graphics.COLOR_BLACK) {
            mForeground = Graphics.COLOR_WHITE;
        } else {
            mForeground = Graphics.COLOR_BLACK;
        }
        mTextColor = mForeground;
    }

    function setValues(
        textPrimary as String,
        textSecondary as String,
        textExtra1 as String?,
        textExtra2 as String?,
        state as Number
    ) as Void {
        mTextPrimary = textPrimary;
        mTextSecondary = textSecondary;
        mTextExtra1 = textExtra1;
        mTextExtra2 = textExtra2;
        mState = state;
        updateStyle();
    }

    function setAlignments(
        fontPrimary as FontType,
        fontSecondary as FontType,
        height1 as Number,
        height2 as Number,
        y1 as Number,
        y2 as Number,
        xShift as Number,
        expandable as Boolean
    ) as Void {
        mBaseFontPrimary = fontPrimary;
        mBaseFontSecondary = fontSecondary;
        mBaseHeight1 = height1;
        mBaseHeight2 = height2;
        mBaseY1 = y1;
        mBaseY2 = y2;
        mXShift = xShift;
        mExpandable = expandable;
        applyGeometry(false);
    }

    function applyGeometry(expanded as Boolean) as Void {
        mIsExpanded = expanded && mExpandable;
        if (mIsExpanded) {
            mFontPrimary = mBaseFontSecondary;
            mFontSecondary = mBaseFontPrimary;
            mHeight1 = mBaseHeight2;
            mHeight2 = mBaseHeight1;
            mY1 = mBaseY1;
            mY2 = mBaseY1 + mBaseHeight2;
        } else {
            mFontPrimary = mBaseFontPrimary;
            mFontSecondary = mBaseFontSecondary;
            mHeight1 = mBaseHeight1;
            mHeight2 = mBaseHeight2;
            mY1 = mBaseY1;
            mY2 = mBaseY2;
        }
    }

    function setSecondaryText(text as String?) as Void {
        if (text != null) {
            mTextSecondary = text;
        }
    }

    function draw(dc as Dc) as Void {
        var screenWidth = dc.getWidth();
        var minWidth = dc.getTextWidthInPixels("01234", mFontSecondary) * 1.5;
        var maxWidth = screenWidth * 0.75;
        var rectWidth = dc.getTextWidthInPixels(mTextSecondary, mFontSecondary) * 1.5;
        rectWidth = rectWidth > minWidth ? rectWidth : minWidth;
        rectWidth = rectWidth < maxWidth ? rectWidth : maxWidth;
        var rectX = (screenWidth / 2) - (rectWidth / 2);

        dc.setColor(mForeground, mBackground);
        dc.clear();

        dc.drawText(
            screenWidth / 2 + mXShift,
            mY2,
            mFontPrimary,
            mTextPrimary,
            Graphics.TEXT_JUSTIFY_CENTER
        );

        dc.setPenWidth(4);
        dc.setColor(mGaugeColor, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(rectX + mXShift, mY1, rectWidth, mHeight1, 50);
        dc.setColor(mBorderColor, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(rectX + mXShift, mY1, rectWidth, mHeight1, 50);
        dc.setColor(mTextColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            screenWidth / 2 + mXShift,
            mY1,
            mFontSecondary,
            mTextSecondary,
            Graphics.TEXT_JUSTIFY_CENTER
        );
    }

    function updateStyle() as Void {
        var seconds = System.getClockTime().sec;
        var expanded = false;

        if ((mState & WORKOUT) != 0) {
            if ((mState & WORKOUT_ALERT_RED) != 0) {
                mTextColor = Graphics.COLOR_WHITE;
                if ((seconds & 1) != 0) {
                    mTextSecondary = mWorkoutRedAlertSetTag;
                    mBorderColor = Graphics.COLOR_RED;
                    mGaugeColor = Graphics.COLOR_DK_BLUE;
                } else {
                    mTextSecondary = mWorkoutRedAlertGoTag;
                    mBorderColor = mBackground;
                    mGaugeColor = Graphics.COLOR_RED;
                }
            } else if ((mState & WORKOUT_ALERT) != 0) {
                if ((seconds & 1) != 0) {
                    mTextSecondary = mWorkoutAlertReadyTag;
                    mTextColor = Graphics.COLOR_WHITE;
                    mBorderColor = mForeground;
                    mGaugeColor = Graphics.COLOR_DK_BLUE;
                } else {
                    mTextColor = mForeground;
                    mBorderColor = Graphics.COLOR_BLUE;
                    mGaugeColor = mBackground;
                }
            } else if ((mState & WORKOUT_OPEN_LAP) != 0) {
                if (seconds % mOpenLapDisplayInSeconds > 0) {
                    mTextColor = Graphics.COLOR_BLACK;
                    mBorderColor = mBackground;
                    mGaugeColor = Graphics.COLOR_YELLOW;
                } else {
                    mTextSecondary = mOpenLapTag;
                    mTextColor = mForeground;
                    mBorderColor = Graphics.COLOR_YELLOW;
                    mGaugeColor = mBackground;
                }
            } else if ((seconds % 5 > 1) || ((mState & DISTANCE) == 0)) {
                mTextColor = mForeground;
                mBorderColor = Graphics.COLOR_BLUE;
                mGaugeColor = mBackground;
            } else {
                expanded = true;
                if (seconds % 10 > 2) {
                    setSecondaryText(mTextExtra1);
                    if ((mState & NAVIGATION) != 0) {
                        mTextColor = mForeground;
                        mBorderColor = Graphics.COLOR_DK_GREEN;
                        mGaugeColor = mBackground;
                    } else {
                        mTextColor = Graphics.COLOR_BLACK;
                        mBorderColor = mBackground;
                        mGaugeColor = Graphics.COLOR_BLUE;
                    }
                } else {
                    setSecondaryText(mTextExtra2);
                    mTextColor = Graphics.COLOR_WHITE;
                    mBorderColor = mBackground;
                    mGaugeColor = Graphics.COLOR_DK_GRAY;
                }
            }
        } else if ((mState & NAVIGATION) != 0) {
            if (seconds % 5 > 1) {
                mTextColor = mForeground;
                mBorderColor = Graphics.COLOR_DK_GREEN;
                mGaugeColor = mBackground;
            } else {
                expanded = true;
                mBorderColor = mBackground;
                if (seconds % 10 > 2) {
                    setSecondaryText(mTextExtra1);
                    mTextColor = Graphics.COLOR_BLACK;
                    mGaugeColor = Graphics.COLOR_DK_GREEN;
                } else {
                    setSecondaryText(mTextExtra2);
                    mTextColor = Graphics.COLOR_WHITE;
                    mGaugeColor = Graphics.COLOR_DK_GRAY;
                }
            }
        } else if ((mState & DISTANCE) != 0) {
            if (seconds % 5 > 1) {
                mTextColor = Graphics.COLOR_WHITE;
                mBorderColor = mBackground;
                mGaugeColor = Graphics.COLOR_DK_GRAY;
            } else {
                expanded = true;
                setSecondaryText(mTextExtra1);
                mTextColor = mForeground;
                mBorderColor = Graphics.COLOR_DK_RED;
                mGaugeColor = mBackground;
            }
        } else {
            mTextSecondary = mDefaultTag;
            mTextColor = mForeground;
            mBorderColor = mBackground;
            mGaugeColor = mBackground;
        }

        applyGeometry(expanded);
    }
}
