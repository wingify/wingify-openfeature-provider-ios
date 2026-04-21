Pod::Spec.new do |s|
  s.name             = 'VWOOpenFeatureProvider'
  s.version          = '0.1.0'
  s.summary          = 'OpenFeature provider for VWO FME iOS SDK'
  s.description      = <<-DESC
VWOOpenFeatureProvider bridges OpenFeature Swift SDK with the VWO FME iOS SDK,
so feature flags can be evaluated through OpenFeature APIs.
  DESC
  s.homepage         = 'https://github.com/wingify/vwo-openfeature-provider-ios'
  s.license          = { :type => 'Apache-2.0' }
  s.author           = { 'Wingify Software Pvt. Ltd.' => 'dev@vwo.com' }
  s.source           = { :git => 'https://github.com/wingify/vwo-openfeature-provider-ios.git', :tag => s.version.to_s }

  s.swift_version    = '5.9'
  s.ios.deployment_target = '14.0'
  s.osx.deployment_target = '11.0'
  s.tvos.deployment_target = '14.0'
  s.watchos.deployment_target = '7.0'

  s.source_files = 'Sources/VWOOpenFeatureProvider/**/*.swift'

  s.dependency 'OpenFeature', '~> 0.3'
  s.dependency 'VWO-FME', '>= 1.16.0'
end

