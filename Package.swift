// swift-tools-version:6.0
import PackageDescription
let package = Package(name:"probe", platforms:[.macOS(.v15)], dependencies:[.package(name:"Core", path:"/Users/martinschabbauer/Documents/01 Leisure/30 App Development/AMS Packing App/Core")], targets:[.executableTarget(name:"probe", dependencies:[.product(name:"PackingLibrary", package:"Core"),.product(name:"PackingCore", package:"Core")], swiftSettings:[.swiftLanguageMode(.v5)])])
