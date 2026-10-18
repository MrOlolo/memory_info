#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint memory_info.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'memory_info'
  s.version          = '0.1.0'
  s.summary          = 'Get device memory info(ram&rom)'
  s.description      = <<-DESC
Get device memory info(ram&rom)
                       DESC
  s.homepage         = 'https://github.com/MrOlolo/memory_info'
  s.license          = { :file => '../LICENSE' }
  s.author           = 'MrOlolo'
  s.source           = { :path => '.' }
  s.source_files = 'memory_info/Sources/memory_info/**/*.swift'
  s.dependency 'Flutter'
  s.platform = :ios, '13.0'
  s.resource_bundles = {'memory_info_privacy' => ['memory_info/Sources/memory_info/PrivacyInfo.xcprivacy']}

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
end
