import Flutter
import UIKit
import home_widget
// import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    // WorkmanagerPlugin.registerPeriodicTask(
    //   withIdentifier: "com.powersync.processing_task",
    //   frequency: NSNumber(value: 15 * 60)  // 15 minutes (minimum)
    // )

    HomeWidgetBackgroundWorker.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
