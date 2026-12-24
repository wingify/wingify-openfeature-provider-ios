Pod::Spec.new do |s|
  s.name             = 'WingifyOpenFeatureProvider'
  s.version          = '1.1.0'
  s.summary          = 'OpenFeature provider for Wingify FME iOS SDK'
  s.description      = <<-DESC
WingifyOpenFeatureProvider bridges OpenFeature Swift SDK with the Wingify FME iOS SDK,
so feature flags can be evaluated through OpenFeature APIs.
  DESC
  s.homepage         = 'https://github.com/wingify/vwo-openfeature-provider-ios'
  s.license          = { :type => 'Apache-2.0', :file => 'LICENSE' }
  s.author           = { 'Wingify Software Pvt. Ltd.' => 'dev@wingify.com' }
  s.source           = { :git => 'https://github.com/wingify/vwo-openfeature-provider-ios.git', :tag => s.version.to_s }

  s.swift_version    = '5.9'
  s.ios.deployment_target = '14.0'
  s.osx.deployment_target = '11.0'
  s.tvos.deployment_target = '14.0'
  s.watchos.deployment_target = '7.0'

  s.source_files = 'Sources/WingifyOpenFeatureProvider/**/*.swift'

  s.dependency 'OpenFeature', '~> 0.3'
  s.dependency 'Wingify-FME', '>= 1.65.0'
end
