tirtc_native_version = '2.6.0-alpha.17'
tirtc_native_owner = ENV['TIRTC_DARWIN_NATIVE_OWNER'].to_s
tirtc_direct_version = ENV['TIRTC_DARWIN_NATIVE_VERSION'].to_s

unless ['', 'bundled', 'direct'].include?(tirtc_native_owner)
  raise "Invalid TIRTC_DARWIN_NATIVE_OWNER: #{tirtc_native_owner}"
end
if tirtc_native_owner == 'direct' && !tirtc_direct_version.empty? && tirtc_direct_version != tirtc_native_version
  raise "Conflicting TiRTC Darwin version #{tirtc_direct_version}; tirtc_flutter requires #{tirtc_native_version}"
end

Pod::Spec.new do |s|
  s.name = 'tirtc_flutter'
  s.version = '1.0.0'
  s.summary = 'Flutter host plugin for TiRTC delivery.'
  s.description = 'Flutter iOS host plugin for TiRTC delivery.'
  s.homepage = 'https://tange.ai/'
  s.license = { :type => 'MIT' }
  s.author = { 'allenfeng' => 'fengjun.dev@gmail.com' }
  s.source = { :path => '.' }
  s.source_files = 'Classes/**/*'
  s.module_name = 'tirtc_flutter'
  s.dependency 'Flutter'
  if tirtc_native_owner == 'direct'
    s.dependency 'TiRTC', tirtc_native_version
  else
    s.vendored_frameworks = 'Frameworks/TiRTC.xcframework', 'Frameworks/WebRTC.xcframework'
    s.libraries = 'c++', 'z'
    s.frameworks = %w[AVFoundation AudioToolbox CoreAudio CoreGraphics CoreMedia CoreVideo Foundation Photos QuartzCore Security SystemConfiguration VideoToolbox]
    s.ios.frameworks = %w[CFNetwork UIKit Metal MetalKit OpenGLES]
  end
  s.static_framework = true
  s.platform = :ios, '13.0'
  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'PRODUCT_NAME' => 'tirtc_flutter',
    'PRODUCT_MODULE_NAME' => 'tirtc_flutter',
    'LD_RUNPATH_SEARCH_PATHS' => '$(inherited) @executable_path/Frameworks @loader_path/Frameworks',
    'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386'
  }
  s.swift_version = '5.0'
end
