<p align="center">

<img    src="https://mk0abtastybwtpirqi5t.kinstacdn.com/wp-content/uploads/picture-solutions-persona-product-flagship.jpg"  width="211"  height="182"  alt="Flagship"/>

</p>

<h3 align="center">Bring your features to life</h3>

![Swift](https://github.com/abtasty/flagship-ios/workflows/Swift/badge.svg)

[![codecov](https://codecov.io/gh/flagship-io/flagship-ios/branch/master/graph/badge.svg?token=IgydLlPtQI)](https://codecov.io/gh/flagship-io/flagship-ios)
[![Cocoapods](https://img.shields.io/cocoapods/v/FlagShip)](https://cocoapods.org/pods/FlagShip)
[![SPM](https://img.shields.io/badge/Swift%20Package%20Manager-compatible-brightgreen)](https://swift.org/package-manager/)
[![license](https://badgen.now.sh/badge/license/MIT/blue)](./LICENSE)
[![Platform](https://img.shields.io/cocoapods/p/FlagShip)](https://docs.developers.flagship.io/docs/ios-sdk)


**Visit [https://developers.flagship.io/](https://docs.developers.flagship.io/docs/ios-sdk) to get started with Flagship.**


## Installation

### Swift Package Manager

In Xcode: **File → Add Package Dependencies…** and enter:

```
https://github.com/flagship-io/flagship-ios.git
```

Use version **6.0.0** or later.

In `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/flagship-io/flagship-ios.git", from: "6.0.0")
]
```

- ABTasty only: add the `Flagship` product.
- Dual-engine (ABTasty + Wingify): add `Flagship` and `FlagshipWingify`.

### CocoaPods

```ruby
pod 'FlagShip', '~> 6.0.0'
# Optional Wingify dual-engine add-on:
# pod 'FlagShip/Wingify', '~> 6.0.0'
```


## Docs

- [Get Started](https://docs.developers.flagship.io/docs/ios-v30x#getting-started) 
- [Initialize and start](https://docs.developers.flagship.io/docs/ios-v30x#initialization)
- [Campaign integration](https://docs.developers.flagship.io/docs/ios-v30x#managing-visitor-campaigns-and-their-flags)
- [Hit tracking](https://docs.developers.flagship.io/docs/ios-v30x#hit-tracking)
- [Release Notes](https://docs.developers.flagship.io/docs/ios-sdk)


## Contributors

- FERGUEN Adel [@ABTastyAdel](https://github.com/ABTastyAdel)

## Licence

[MIT License.](https://github.com/abtasty/flagship-ios/blob/master/LICENSE)

## About Flagship
​
<img src="https://www.flagship.io/wp-content/uploads/Flagship-horizontal-black-wake-AB.png" alt="drawing" width="150"/>
​
[Flagship by AB Tasty](https://www.flagship.io/) is a feature flagging platform for modern engineering and product teams. It eliminates the risks of future releases by separating code deployments from these releases :bulb: With Flagship, you have full control over the release process. You can:
​
- Switch features on or off through remote config.
- Automatically roll-out your features gradually to monitor performance and gather feedback from your most relevant users.
- Roll back any feature should any issues arise while testing in production.
- Segment users by granting access to a feature based on certain user attributes.
- Carry out A/B tests by easily assigning feature variations to groups of users.
​
<img src="https://www.flagship.io/wp-content/uploads/demo-setup.png" alt="drawing" width="600"/>

Flagship also allows you to choose whatever implementation method works for you from our many available SDKs or directly through a REST API. Additionally, our architecture is based on multi-cloud providers that offer high performance and highly-scalable managed services.

​
**To learn more:**
​
- [Solution overview](https://www.flagship.io/#showvideo) - A 5mn video demo :movie_camera:
- [Documentation](https://docs.developers.flagship.io/) - Our dev portal with guides, how tos, API and SDK references
- [Sign up for a free trial](https://www.flagship.io/sign-up/) - Create your free account
- [Guide to feature flagging](https://www.flagship.io/feature-flags/) - Everyhting you need to know about feature flag related use cases
- [Blog](https://www.flagship.io/blog/) - Additional resources about release management
