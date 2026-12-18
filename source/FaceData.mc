import Toybox.ActivityMonitor;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;

class FaceData {
    var heartRate as Number?;
    var bodyBattery as Number?;
    var battery as Number = 0;
    var recoveryMinutes as Number?;
    var temperature as Number?;
    var fahrenheit as Boolean = false;
    var weatherCondition as Number?;
    var sunrise as String = "--:--";
    var sunset as String = "--:--";

    function initialize() {
    }

    function refresh(now as Time.Moment) as Void {
        heartRate = readHeartRate(now);
        bodyBattery = readBodyBattery(now);
        battery = Math.round(System.getSystemStats().battery).toNumber();
        recoveryMinutes = readRecovery();

        var conditions = Weather.getCurrentConditions();
        readWeather(conditions);
        sunrise = readSun(true, conditions, now);
        sunset = readSun(false, conditions, now);
    }

    private function nativeNumber(kind as Complications.Type) as Number? {
        try {
            var value = Complications.getComplication(new Complications.Id(kind)).value;
            if (value instanceof Number) {
                return value;
            }
        } catch (e instanceof Complications.ComplicationNotFoundException) {
            // Some metrics may be absent on this firmware or in the simulator.
        }
        return null;
    }

    private function readHeartRate(now as Time.Moment) as Number? {
        var current = nativeNumber(Complications.COMPLICATION_TYPE_HEART_RATE);
        if (validHeartRate(current)) {
            return current;
        }

        var samples = ActivityMonitor.getHeartRateHistory(8, true);
        var sample = samples.next();
        while (sample != null) {
            var when = sample.when;
            if (when != null && isRecent(now, when, 600) && validHeartRate(sample.heartRate)) {
                return sample.heartRate;
            }
            sample = samples.next();
        }
        return null;
    }

    private function validHeartRate(value as Number?) as Boolean {
        return value != null && value > 0 && value < ActivityMonitor.INVALID_HR_SAMPLE;
    }

    private function readBodyBattery(now as Time.Moment) as Number? {
        var current = nativeNumber(Complications.COMPLICATION_TYPE_BODY_BATTERY);
        if (current != null && current >= 0 && current <= 100) {
            return current;
        }

        if (SensorHistory has :getBodyBatteryHistory) {
            var samples = SensorHistory.getBodyBatteryHistory({
                :period => 8,
                :order => SensorHistory.ORDER_NEWEST_FIRST
            });
            var sample = samples.next();
            while (sample != null && isRecent(now, sample.when, 1800)) {
                var value = sample.data;
                if (value != null && value >= 0 && value <= 100) {
                    return value.toNumber();
                }
                sample = samples.next();
            }
        }
        return null;
    }

    private function readRecovery() as Number? {
        var minutes = nativeNumber(Complications.COMPLICATION_TYPE_RECOVERY_TIME);
        if (minutes != null && minutes >= 0) {
            return minutes;
        }

        var info = ActivityMonitor.getInfo();
        if (info has :timeToRecovery) {
            var hours = info.timeToRecovery;
            if (hours != null && hours >= 0) {
                return hours * 60;
            }
        }
        return null;
    }

    private function readWeather(conditions as Weather.CurrentConditions?) as Void {
        fahrenheit = System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE;
        temperature = null;
        weatherCondition = null;
        if (conditions == null) {
            return;
        }

        weatherCondition = conditions.condition;
        var celsius = conditions.temperature;
        if (celsius != null) {
            var displayTemperature = fahrenheit ? celsius.toFloat() * 1.8 + 32 : celsius.toFloat();
            temperature = Math.round(displayTemperature).toNumber();
        }
    }

    private function readSun(rise as Boolean, conditions as Weather.CurrentConditions?,
            now as Time.Moment) as String {
        var kind = rise ? Complications.COMPLICATION_TYPE_SUNRISE
                        : Complications.COMPLICATION_TYPE_SUNSET;
        var seconds = nativeNumber(kind);
        if (seconds != null && seconds >= 0 && seconds < 86400) {
            return formatTime(seconds / 3600, (seconds / 60) % 60);
        }

        if (conditions != null) {
            var location = conditions.observationLocationPosition;
            if (location != null) {
                var event = rise ? Weather.getSunrise(location, now) : Weather.getSunset(location, now);
                if (event != null) {
                    var local = Gregorian.info(event, Time.FORMAT_SHORT);
                    return formatTime(local.hour, local.min);
                }
            }
        }
        return "--:--";
    }

    private function isRecent(now as Time.Moment, recorded as Time.Moment, limit as Number) as Boolean {
        var age = now.value() - recorded.value();
        return age >= 0 && age <= limit;
    }

    static function formatTime(hour as Number, minute as Number) as String {
        return hour.format("%02d") + ":" + minute.format("%02d");
    }
}
