Pod::Spec.new do |s|
  s.name = 'TiRTC'
  s.version = '2.6.0-alpha.18'
  s.summary = 'Bundled TiRTC native SDK'
  s.homepage = 'https://tange.ai/'
  s.license = { :type => 'MIT', :file => 'LICENSE' }
  s.author = { 'Tange AI' => 'support@tange.ai' }
  s.source = { :http => 'https://tange.ai/tirtc-self-contained.zip' }
  s.ios.deployment_target = '13.0'
  s.vendored_frameworks = 'TiRTC.xcframework', 'WebRTC.xcframework'
  s.libraries = 'c++', 'z'
  s.frameworks = %w[AVFoundation AudioToolbox CoreAudio CoreGraphics CoreMedia CoreVideo Foundation Photos QuartzCore Security SystemConfiguration VideoToolbox]
  s.ios.frameworks = %w[CFNetwork UIKit Metal MetalKit OpenGLES]
end
