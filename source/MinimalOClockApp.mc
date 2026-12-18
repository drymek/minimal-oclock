import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class MinimalOClockApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var view = new MinimalOClockView();
        return [view, new MinimalOClockDelegate(view)];
    }
}


class MinimalOClockDelegate extends WatchUi.WatchFaceDelegate {
    private var _view as MinimalOClockView;

    function initialize(view as MinimalOClockView) {
        WatchFaceDelegate.initialize();
        _view = view;
    }

    function onPress(clickEvent as WatchUi.ClickEvent) as Boolean {
        _view.toggleSeconds();
        return true;
    }
}
