//
//  FSConfigViewController.swift
//  QApp
//
//  Created by Adel on 23/11/2020.
//  Copyright © 2020 FlagShip. All rights reserved.
//

import Flagship
import UIKit
import Wingify_FME

class FSConfigViewController: UIViewController, UITextFieldDelegate, FSJsonEditorDelegate {
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }

    @IBOutlet var allowTrackingSwitch: UISwitch?
    @IBOutlet var apiKetTextField: UITextField?
    @IBOutlet var authenticateSwitch: UISwitch?
    @IBOutlet var envIdTextField: UITextField?
    @IBOutlet var modeBtn: UIButton?
    @IBOutlet var resetBtn: UIButton?
    @IBOutlet var startBtn: UIButton?
    @IBOutlet var timeOutFiled: UITextField?
    @IBOutlet var visitorCtxLabel: UILabel?
    @IBOutlet var visitorIdTextField: UITextField?
    @IBOutlet var createBtn: UIButton?
    @IBOutlet var fetchBtn: UIButton?

    var delegate: FSConfigViewDelegate?

    override func viewDidLoad() {
        super.viewDidLoad()

        // Set envid
        envIdTextField?.text = UserDefaults.standard.value(forKey: "idKey") as? String ?? ""
        apiKetTextField?.text = UserDefaults.standard.value(forKey: "idApiKey") as? String ?? ""

        // self.visitorIdTextField?.text = nil
        view.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(hideKeyBoard)))
        visitorCtxLabel?.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(showEditContext)))
        visitorCtxLabel?.isUserInteractionEnabled = true

        // Config mode button
        modeBtn?.setTitle("API", for: .normal)
        modeBtn?.setTitle(" BUCKETING ", for: .selected)

        FSCTools.roundButton(modeBtn)
        FSCTools.roundButton(startBtn)
        FSCTools.roundButton(resetBtn)
        FSCTools.roundButton(createBtn)
        createBtn?.isEnabled = false
    }

    // Hide KeyBoard
    @objc func hideKeyBoard() {
        view.endEditing(true)
    }

    // Hide KeyBoard
    @objc func showEditContext() {
        /// Display json textView
        DispatchQueue.main.async {
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            if let contextCtrl = storyboard.instantiateViewController(withIdentifier: "FSJsonEditorCtrl") as? FSJsonEditorCtrl {
                /// push view
                contextCtrl.modalPresentationStyle = .popover
                contextCtrl.delegate = self
                self.present(contextCtrl, animated: true) {}
            }
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }

    @IBAction func onClikcStart() {
        Task {
            // Get the mode
            var mode: FSMode = modeBtn?.isSelected ?? false ? .BUCKETING : .DECISION_API

            // Retreive the timeout value
            var timeOut = 2.0 /// Default value is 2 seconds

            if let timeOutInputValue = Double(timeOutFiled?.text ?? "2") {
                timeOut = timeOutInputValue
            }

            // Create config object
            let fsConfig: FlagshipConfig

            let fsConfigBuilder = FSConfigBuilder().DecisionApi().withTimeout(timeOut).withOnSdkStatusChanged { newState in

                if newState == .SDK_INITIALIZED || newState == .SDK_PANIC || newState == .SDK_INITIALIZING {
                    DispatchQueue.main.async {
                        self.createBtn?.isEnabled = true
                    }

                    if mode == .BUCKETING {
                        Flagship.sharedInstance.sharedVisitor?.fetchFlags {
                            self.delegate?.onGetSdkReady()
                        }
                    }
                }
            }.withLogLevel(.ALL).withOnVisitorExposed { v, fromFlag in

                print("------- On visitor exposed callback ----------")
                print(v.toJson())

                print(fromFlag.toJson())
                print("------- On visitor exposed callback ----------")
            }

            if mode == .DECISION_API {
                fsConfig = fsConfigBuilder.DecisionApi().build()
            } else {
                fsConfig = fsConfigBuilder.Bucketing().build()
            }

            // Start the sdk
            let wingifyInitOption = WingifyInitOptions(sdkKey: "73c63ee95378e9ce220f8d200295cbaf", accountId: 931144, logLevel: .debug, cachedSettingsExpiryTime: 60000)
             Flagship.sharedInstance.start(envId: "d5j4929gqnhg00c3hr2g", apiKey: "SLVyaIuzkwtPWKfFTGSrJJpZnBnebGzeCniLjBrt", config: fsConfig, wingifyInitOptions: wingifyInitOption)

            print("This is on the main actor.") // envIdTextField?.text ??
//            try await Flagship.sharedInstance.start(envId: envIdTextField?.text ?? "", apiKey: apiKetTextField?.text ?? "", config: fsConfig, wingifyInitOptions: wingifyInitOption)

            print("END OF START SDK CALL")
        }
    }

    @IBAction func onClickCreateVisitor() {
        fetchBtn?.isEnabled = true
        let visitorTest = createVisitor()

        visitorTest.updateContext(["segment": "coffee", "isQA": true, "testing_tracking_manager": true, "isPreRelease": true, "test": 12])

        delegate?.onGetSdkReady()
    }

    @IBAction func fetchFlags() {
        Flagship.sharedInstance.sharedVisitor?.fetchFlags(onFetchCompleted: {
            let st = Flagship.sharedInstance.getStatus()
            if st == .SDK_INITIALIZED {
                self.delegate?.onGetSdkReady()
                DispatchQueue.main.async {
                    self.createBtn?.isEnabled = true
                }
            } else if st == .SDK_PANIC {
                self.delegate?.onGetSdkReady()
                DispatchQueue.main.async {
                    self.createBtn?.isEnabled = true
                }
                self.showErrorMessage("Flagship, Panic Mode Activated")
            } else {
                self.showErrorMessage("Sorry, something went wrong, please check your envId and apiKey")
            }
        })
    }

    @IBAction func onStartCollecting() {
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first
        {
            print("Start collecting emotion AI")
            Flagship.sharedInstance.sharedVisitor?.collectEmotionsAIEvents(window: window, screenName: "LoginScreen")
        }
    }

    func createVisitor() -> FSVisitor {
        let userIdToSet: String = "test"//visitorIdTextField?.text ?? ""

        let context: [String: Any] = ["segment": "coffee", "isQA": true, "testing_tracking_manager": true, "isPreRelease": true, "test": 12, "keyReleaseBucket": 12, "keyReleaseBucketMardi": "mardi", "keyBucketTer": "test", "keyBucket": true, "abcdef": 12.0, "condition1": "segment"]

        // let userIdToSet = "iosUser_\(UUID().uuidString)"

       
        return Flagship.sharedInstance.newVisitor(visitorId: userIdToSet, hasConsented: allowTrackingSwitch?.isOn ?? true).withContext(context: context).isAuthenticated(authenticateSwitch?.isOn ?? false).withOnFlagStatusChanged { newStatus in

            print("######################### The withOnFlagStatusChanged callback is called with status is \(newStatus) ######################")

        }.withOnFlagStatusFetchRequired { reason in

            print(" ######################### The callback withOnFlagStatusFetchRequired is called reason status is \(reason) ######################")

        }.withOnFlagStatusFetched {
            print(" ########################## The callback withOnFlagStatusFetched is called - now fetched #############################")
        }.build()
    }

    func showErrorMessage(_ msg: String) {
        DispatchQueue.main.async {
            let alertCtrl = UIAlertController(title: "Start", message: msg, preferredStyle: .alert)
            alertCtrl.addAction(UIAlertAction(title: "OK", style: .cancel, handler: nil))
            self.present(alertCtrl, animated: true, completion: nil)
        }
    }

    @IBAction func onSwichAuthenticate() {
        if authenticateSwitch?.isOn ?? false {
            print(" @@@@@@@@@@@@@@@@@@@@@@ AUTHENTICATE IS TRUE @@@@@@@@@@@@@@@@@@@@@@@@@")
        } else {
            print(" @@@@@@@@@@@@@@@@@@@@@@ AUTHENTICATE IS FALSE @@@@@@@@@@@@@@@@@@@@@@@@@")
        }
    }

    @IBAction func onSwitchTracking() {
        Flagship.sharedInstance.sharedVisitor?.setConsent(hasConsented: allowTrackingSwitch?.isOn ?? false)

        if allowTrackingSwitch?.isOn ?? false {
            print(" @@@@@@@@@@@@@@@@@@@@@@ AllowTracking @@@@@@@@@@@@@@@@@@@@@@@@@")

        } else {
            print(" @@@@@@@@@@@@@@@@@@@@@@ No Tracking @@@@@@@@@@@@@@@@@@@@@@@@@")
        }
    }

    @IBAction func onClickModeBtn() {
        /// If sselected ====> Bucketing mode
        if let isSelectd = modeBtn?.isSelected {
            modeBtn?.isSelected = !isSelectd
        }
    }

    @IBAction func onClicResetBtn() {
        delegate?.onResetSdk()
        UserDefaults.standard.removeObject(forKey: "FlagShipIdKey")
        // set the api key and envid
        envIdTextField?.text = UserDefaults.standard.value(forKey: "idKey") as? String ?? ""
        apiKetTextField?.text = UserDefaults.standard.value(forKey: "idApiKey") as? String ?? ""
        visitorIdTextField?.text = nil
        authenticateSwitch?.isOn = false
        visitorCtxLabel?.text = nil
        modeBtn?.isSelected = false
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        hideKeyBoard()
        return true
    }

    func textFieldDidBeginEditing(_ textField: UITextField) {}

    // Delegate JsonEditor
    func onUpdateContextFromEditor() {
        DispatchQueue.main.async {
            if let visitor = Flagship.sharedInstance.sharedVisitor {
                // Get the current context for you application
                self.visitorCtxLabel?.text = String(format: "%@", visitor.getContext())
            }
        }
    }

//    func doc() {
//        // Instanciate Custom cache manager
//        let customCacheManager = FSCacheManager(CustomVisitorCache(), CustomHitCache())
//
//        // Start the Flagship sdk
//        Flagship.sharedInstance.start(envId: "_ENV_ID_", apiKey: "_API_KEY_", config: FSConfigBuilder()
//            .DecisionApi()
//            .withCacheManager(customCacheManager)
//            .build())
//
//        Flagship.sharedInstance.close()
//    }
}

// Delegate
protocol FSConfigViewDelegate {
    func onGetSdkReady()
    func onResetSdk()
}

//
public class CustomVisitorCache: FSVisitorCacheDelegate {
    public func cacheVisitor(visitorId: String, _ visitorData: Data) {
        // Save the Data that represent the information for visitorId
    }

    public func lookupVisitor(visitorId: String) -> Data? {
        // Return the saved data of visitorId
        return Data()
    }

    public func flushVisitor(visitorId: String) {
        // Remove the data for visitorId
    }
}

public class CustomHitCache: FSHitCacheDelegate {
    // Save the dictionary that represent hits
    public func cacheHits(hits: [String: [String: Any]]) {}

    // Return the saved hit in your database
    public func lookupHits() -> [String: [String: Any]] {
        return [:]
    }

    // Remove the hit's id given with List
    public func flushHits(hitIds: [String]) {}

    // Remove all hits in database
    public func flushAllHits() {}
}
