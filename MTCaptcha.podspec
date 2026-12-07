Pod::Spec.new do |s|
  s.name             = 'MTCaptcha'
  s.version          = '1.0.0'
  s.summary          = 'Official iOS SDK for MTCaptcha.'
  s.description      = <<-DESC
  MTCaptcha iOS SDK embeds the MTCaptcha widget in a WKWebView and exposes
  verified / expired / error callbacks for UIKit and SwiftUI apps.
  DESC
  s.homepage         = 'https://github.com/mtcaptcha-public/ios-mtcaptcha'
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { 'MTCaptcha Public' => 'support@mtcaptcha.com' }
  s.source           = { :git => 'https://github.com/mtcaptcha-public/ios-mtcaptcha.git', :tag => s.version.to_s }
  s.ios.deployment_target = '13.0'
  s.swift_version    = '5.9'
  s.source_files     = 'Sources/MTCaptcha/**/*.swift'
  s.frameworks       = 'UIKit', 'WebKit'
end
