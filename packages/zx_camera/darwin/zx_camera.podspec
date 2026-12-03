#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint zx_camera.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'zx_camera'
  s.version          = '0.0.1'
  s.summary          = 'A fast camera: frames without copies for native code and background isolates, a smooth preview and full camera control.'
  s.description      = <<-DESC
A fast camera: frames without copies for native code and background isolates, a smooth preview and full camera control.
                       DESC
  s.homepage         = 'https://github.com/khoren93/flutter_zxing/tree/main/packages/zx_camera'
  s.license          = { :file => '../LICENSE' }
  s.author           = 'Khoren Markosyan'
  s.source           = { :path => '.' }
  s.source_files = 'zx_camera/Sources/zx_camera/**/*'

  # Set the deployment targets for both iOS and macOS.
  s.ios.deployment_target = '15.0'
  s.osx.deployment_target = '12.0'

  # Define the platform-specific dependencies.
  s.ios.dependency 'Flutter'
  s.osx.dependency 'FlutterMacOS'

  # Flutter.framework does not contain a i386 slice, which is specific to iOS.
  s.ios.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.osx.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }

  s.swift_version = '5.0'

  # If your plugin requires a privacy manifest, for example if it uses any
  # required reason APIs, update the PrivacyInfo.xcprivacy file to describe your
  # plugin's privacy impact, and then uncomment this line. For more information,
  # see https://developer.apple.com/documentation/bundleresources/privacy_manifest_files
  # s.resource_bundles = {'zx_camera_privacy' => ['zx_camera/Sources/zx_camera/PrivacyInfo.xcprivacy']}
end
