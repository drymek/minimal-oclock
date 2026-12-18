import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;
import Toybox.Weather;

class MinimalOClockView extends WatchUi.WatchFace {
    const WHITE = 0xffffff;
    const BLUE = 0x0055aa;
    const RED = 0xaa0000;
    const RULE = 0xaaaaaa;
    const BATTERY_BAR_WIDTH = 203; // Widest clock ink bounds, including 00:00.
    const HEART_ARC_WIDTH = (BATTERY_BAR_WIDTH * 90 + 50) / 100;
    const HEART_RATE_MIN = 50;
    const HEART_RATE_MAX = 120;
    const SECONDS_MODE_MS = 15000;
    const CLOCK_TEXT_Y = 90;
    // Advance reductions after each character of HH:mm.
    const CLOCK_TIGHTENING = [10, 3, 3, 10, 0];
    // The seconds glyph box is centered between y=163 and the 6 o'clock tick at y=241.
    const SECONDS_TEXT_Y = 185;
    const EDGE_ARC_RADIUS = 128;
    const EDGE_ARC_PEN_WIDTH = 6;

    const WEEKDAYS = ["NIEDZIELA", "PONIEDZIAŁEK", "WTOREK", "ŚRODA",
                      "CZWARTEK", "PIĄTEK", "SOBOTA"];
    const MONTHS = ["STY", "LUT", "MAR", "KWI", "MAJ", "CZE",
                    "LIP", "SIE", "WRZ", "PAŹ", "LIS", "GRU"];

    private var _data as FaceData;
    private var _minute as Number?;
    private var _secondsStartedAt as Number?;

    private var _clockFont as BitmapText;
    private var _secondsFont as BitmapText;
    private var _dateFont as BitmapText;
    private var _mediumFont as BitmapText;
    private var _valueFont as BitmapText;

    private var _heart as Graphics.BitmapType;
    private var _body as Graphics.BitmapType;
    private var _recovery as Graphics.BitmapType;
    private var _rise as Graphics.BitmapType;
    private var _set as Graphics.BitmapType;
    private var _weatherIcons as Array<Graphics.BitmapType>;

    function initialize() {
        WatchFace.initialize();
        _data = new FaceData();

        _clockFont = new BitmapText(WatchUi.loadResource(Rez.Drawables.ManropeClock)
            as Graphics.BitmapType, ManropeGlyphs.CLOCK);
        _secondsFont = new BitmapText(WatchUi.loadResource(Rez.Drawables.ManropeSeconds)
            as Graphics.BitmapType, ManropeGlyphs.SECONDS);
        _dateFont = new BitmapText(WatchUi.loadResource(Rez.Drawables.ManropeDate)
            as Graphics.BitmapType, ManropeGlyphs.DATE);
        _mediumFont = new BitmapText(WatchUi.loadResource(Rez.Drawables.ManropeMedium)
            as Graphics.BitmapType, ManropeGlyphs.MEDIUM);
        _valueFont = new BitmapText(WatchUi.loadResource(Rez.Drawables.ManropeValue)
            as Graphics.BitmapType, ManropeGlyphs.VALUE);

        _heart = WatchUi.loadResource(Rez.Drawables.Heart) as Graphics.BitmapType;
        _body = WatchUi.loadResource(Rez.Drawables.Body) as Graphics.BitmapType;
        _recovery = WatchUi.loadResource(Rez.Drawables.Recovery) as Graphics.BitmapType;
        _rise = WatchUi.loadResource(Rez.Drawables.Rise) as Graphics.BitmapType;
        _set = WatchUi.loadResource(Rez.Drawables.Set) as Graphics.BitmapType;
        _weatherIcons = [
            WatchUi.loadResource(Rez.Drawables.WeatherUnknown) as Graphics.BitmapType,
            WatchUi.loadResource(Rez.Drawables.WeatherSun) as Graphics.BitmapType,
            WatchUi.loadResource(Rez.Drawables.WeatherPartly) as Graphics.BitmapType,
            WatchUi.loadResource(Rez.Drawables.WeatherCloud) as Graphics.BitmapType,
            WatchUi.loadResource(Rez.Drawables.WeatherRain) as Graphics.BitmapType,
            WatchUi.loadResource(Rez.Drawables.WeatherSnow) as Graphics.BitmapType,
            WatchUi.loadResource(Rez.Drawables.WeatherStorm) as Graphics.BitmapType,
            WatchUi.loadResource(Rez.Drawables.WeatherFog) as Graphics.BitmapType,
            WatchUi.loadResource(Rez.Drawables.WeatherWind) as Graphics.BitmapType
        ];
    }

    function onShow() as Void {
        _minute = null;
    }

    function onHide() as Void {
        _secondsStartedAt = null;
    }

    function onEnterSleep() as Void {
        if (_secondsStartedAt != null) {
            _secondsStartedAt = null;
            WatchUi.requestUpdate();
        }
    }

    function toggleSeconds() as Void {
        _secondsStartedAt = secondsActive() ? null : System.getTimer();
        WatchUi.requestUpdate();
    }

    private function secondsActive() as Boolean {
        var startedAt = _secondsStartedAt;
        if (startedAt == null) {
            return false;
        }
        var elapsed = System.getTimer() - startedAt;
        return elapsed >= 0 && elapsed < SECONDS_MODE_MS;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var now = Time.now();
        var date = Gregorian.info(now, Time.FORMAT_SHORT);
        var minute = now.value() / 60;
        if (_minute != minute) {
            _data.refresh(now);
            _minute = minute;
        }

        dc.setColor(WHITE, WHITE);
        dc.clear();
        _clockFont.drawTabularCentered(dc, CLOCK_TEXT_Y, FaceData.formatTime(date.hour, date.min), CLOCK_TIGHTENING);
        drawBatteryBar(dc);

        if (secondsActive()) {
            drawSecondsMode(dc, date.sec);
            return;
        }
        _secondsStartedAt = null;

        drawHeader(dc, date);
        dc.setColor(RULE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawLine(130, 172, 130, 211);
        drawLeftMetric(dc, 99, 172, _rise, _data.sunrise);
        drawMetric(dc, 145, 172, _set, _data.sunset);
        drawLeftMetric(dc, 99, 195, _body, numberText(_data.bodyBattery, ""));
        drawMetric(dc, 145, 195, _recovery, recoveryText(_data.recoveryMinutes));
        drawHeartRate(dc);
    }

    private function drawSecondsMode(dc as Graphics.Dc, seconds as Number) as Void {
        _secondsFont.drawTabularCentered(dc, SECONDS_TEXT_Y, seconds.format("%02d"), null);

        var centerX = dc.getWidth() / 2;
        var centerY = dc.getHeight() / 2;
        dc.setColor(RULE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(EDGE_ARC_PEN_WIDTH);
        dc.drawCircle(centerX, centerY, EDGE_ARC_RADIUS);
        if (seconds > 0) {
            dc.setColor(BLUE, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(centerX, centerY, EDGE_ARC_RADIUS, Graphics.ARC_CLOCKWISE, 90,
                (450 - seconds * 6) % 360);
        }

        var outer = 121;
        for (var tick = 0; tick < 60; tick += 1) {
            var major = tick % 5 == 0;
            var inner = outer - (major ? 9 : 5);
            var angle = tick * Math.PI / 30;
            var x = Math.sin(angle);
            var y = -Math.cos(angle);
            dc.setColor(tick < seconds ? BLUE : RULE, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(major ? 2 : 1);
            dc.drawLine(
                centerX + Math.round(x * inner), centerY + Math.round(y * inner),
                centerX + Math.round(x * outer), centerY + Math.round(y * outer)
            );
        }
        dc.setPenWidth(1);
    }

    private function drawHeader(dc as Graphics.Dc, date as Gregorian.Info) as Void {
        var weekday = WEEKDAYS[(date.day_of_week as Number) - 1];
        var month = MONTHS[(date.month as Number) - 1];
        var dateText = date.day.format("%02d") + " " + month;
        var center = dc.getWidth() / 2;
        var right = center - 7;
        _mediumFont.draw(dc, right - _mediumFont.width(weekday), 49, weekday);
        _dateFont.draw(dc, right - _dateFont.width(dateText), 65, dateText);

        var suffix = _data.fahrenheit ? "°F" : "°C";
        var temperature = numberText(_data.temperature, suffix);
        var weatherX = center + 7;
        dc.drawBitmap(weatherX, 53, _weatherIcons[weatherIcon(_data.weatherCondition)]);
        _dateFont.draw(dc, weatherX + 30, 59, temperature);
    }

    private function drawBatteryBar(dc as Graphics.Dc) as Void {
        var width = BATTERY_BAR_WIDTH;
        var x = (dc.getWidth() - width) / 2;
        var y = 157;
        var height = 6;
        var charged = (_data.battery * width + 50) / 100;

        dc.setColor(RULE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, y, width, height);
        if (charged > 0) {
            dc.setColor(BLUE, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x, y, charged, height);
        }
    }

    private function drawHeartRate(dc as Graphics.Dc) as Void {
        var center = dc.getWidth() / 2;
        var centerY = dc.getHeight() / 2;
        // Use the chord width, allowing for the arc's six-pixel stroke.
        var halfAngle = Math.round(Math.asin((HEART_ARC_WIDTH - 4) / (2.0 * EDGE_ARC_RADIUS)) * 180 / Math.PI).toNumber();
        var start = 270 - halfAngle;
        var end = 270 + halfAngle;
        dc.setPenWidth(EDGE_ARC_PEN_WIDTH);
        dc.setColor(RULE, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(center, centerY, EDGE_ARC_RADIUS, Graphics.ARC_COUNTER_CLOCKWISE, start, end);

        var rate = _data.heartRate;
        if (rate != null && rate > HEART_RATE_MIN) {
            var capped = rate > HEART_RATE_MAX ? HEART_RATE_MAX : rate;
            var filledEnd = start + (capped - HEART_RATE_MIN) * (end - start)
                / (HEART_RATE_MAX - HEART_RATE_MIN);
            dc.setColor(RED, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(center, centerY, EDGE_ARC_RADIUS, Graphics.ARC_COUNTER_CLOCKWISE, start, filledEnd);
        }

        var value = numberText(rate, "");
        var left = (dc.getWidth() - 21 - _valueFont.width(value)) / 2;
        drawMetric(dc, left, 224, _heart, value);
    }

    private function drawLeftMetric(dc as Graphics.Dc, iconX as Number, y as Number,
            icon as Graphics.BitmapType, value as String) as Void {
        _valueFont.draw(dc, iconX - 5 - _valueFont.width(value), y, value);
        dc.drawBitmap(iconX, y, icon);
    }

    private function drawMetric(dc as Graphics.Dc, x as Number, y as Number,
            icon as Graphics.BitmapType, value as String) as Void {
        dc.drawBitmap(x, y, icon);
        _valueFont.draw(dc, x + 21, y, value);
    }

    private function numberText(value as Number?, suffix as String) as String {
        return value == null ? "--" : value.toString() + suffix;
    }

    private function recoveryText(minutes as Number?) as String {
        if (minutes == null) {
            return "--";
        }
        // Show full hours at >= 1 h, without understating the remaining time.
        if (minutes >= 60) {
            return ((minutes + 59) / 60).toString() + "h";
        }
        return minutes.toString() + "m";
    }

    private function weatherIcon(condition as Number?) as Number {
        if (condition == null) {
            return 0;
        }

        switch (condition) {
            case Weather.CONDITION_CLEAR:
            case Weather.CONDITION_MOSTLY_CLEAR:
            case Weather.CONDITION_FAIR:
                return 1; // Clear
            case Weather.CONDITION_PARTLY_CLOUDY:
            case Weather.CONDITION_PARTLY_CLEAR:
                return 2; // Partly cloudy
            case Weather.CONDITION_MOSTLY_CLOUDY:
            case Weather.CONDITION_CLOUDY:
            case Weather.CONDITION_THIN_CLOUDS:
                return 3; // Cloudy
            case Weather.CONDITION_RAIN:
            case Weather.CONDITION_SCATTERED_SHOWERS:
            case Weather.CONDITION_UNKNOWN_PRECIPITATION:
            case Weather.CONDITION_LIGHT_RAIN:
            case Weather.CONDITION_HEAVY_RAIN:
            case Weather.CONDITION_LIGHT_SHOWERS:
            case Weather.CONDITION_SHOWERS:
            case Weather.CONDITION_HEAVY_SHOWERS:
            case Weather.CONDITION_CHANCE_OF_SHOWERS:
            case Weather.CONDITION_DRIZZLE:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN:
            case Weather.CONDITION_FREEZING_RAIN:
                return 4; // Rain
            case Weather.CONDITION_SNOW:
            case Weather.CONDITION_WINTRY_MIX:
            case Weather.CONDITION_HAIL:
            case Weather.CONDITION_LIGHT_SNOW:
            case Weather.CONDITION_HEAVY_SNOW:
            case Weather.CONDITION_LIGHT_RAIN_SNOW:
            case Weather.CONDITION_HEAVY_RAIN_SNOW:
            case Weather.CONDITION_RAIN_SNOW:
            case Weather.CONDITION_ICE:
            case Weather.CONDITION_CHANCE_OF_SNOW:
            case Weather.CONDITION_CHANCE_OF_RAIN_SNOW:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_SNOW:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN_SNOW:
            case Weather.CONDITION_FLURRIES:
            case Weather.CONDITION_SLEET:
            case Weather.CONDITION_ICE_SNOW:
                return 5; // Snow and ice
            case Weather.CONDITION_THUNDERSTORMS:
            case Weather.CONDITION_SCATTERED_THUNDERSTORMS:
            case Weather.CONDITION_CHANCE_OF_THUNDERSTORMS:
                return 6; // Thunderstorms
            case Weather.CONDITION_FOG:
            case Weather.CONDITION_HAZY:
            case Weather.CONDITION_MIST:
            case Weather.CONDITION_DUST:
            case Weather.CONDITION_SMOKE:
            case Weather.CONDITION_SAND:
            case Weather.CONDITION_SANDSTORM:
            case Weather.CONDITION_VOLCANIC_ASH:
            case Weather.CONDITION_HAZE:
                return 7; // Fog or reduced visibility
            case Weather.CONDITION_WINDY:
            case Weather.CONDITION_TORNADO:
            case Weather.CONDITION_SQUALL:
            case Weather.CONDITION_HURRICANE:
            case Weather.CONDITION_TROPICAL_STORM:
                return 8; // Wind
        }
        return 0;
    }
}
