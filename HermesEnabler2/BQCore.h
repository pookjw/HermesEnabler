#pragma once
#import <Foundation/Foundation.h>


extern NSString * const BQErrorDomain;
extern NSString * const BQNoSandboxTokenError;

// ---- logging / paths -------------------------------------------------------
void BQLog(NSString *fmt, ...);
NSString *BQLogPath(void);
NSString *BQDocuments(void);
NSString *BQGroupRoot(void);
NSString *BQGroupID(void);
NSArray<NSString *> *BQGroupIDs(void);
dispatch_queue_t BQWorkQueue(void);

// ---- init ------------------------------------------------------------------
BOOL BQCoreInit(void);

// ---- sandbox escape lease --------------------------------------------------
// Escape to `target` (an MCM container or a directory inside one). On success
// returns a sandbox-extension handle >= 0 and sets *linkOut to a path that
// resolves to `target` (the app group's Library/Caches symlink). Call
// BQEndEscape() to release and restore the app group.
int64_t BQEscape(NSString *target, NSString **linkOut);
void BQEndEscape(int64_t handle);

// Experimental class-2 parent fallback. Off by default because moving the
// app's own Library can be killed by the sandbox on some builds. Enable from
// Settings only when an app group is unavailable.
BOOL BQClass2ParentEnabled(void);
void BQSetClass2ParentEnabled(BOOL on);
BOOL BQCheckAccess(NSString *target, BOOL writable, NSString **err);

// ---- MobileGestalt ---------------------------------------------------------
NSMutableDictionary *BQLoadGestalt(NSString **err);
BOOL BQSaveGestalt(NSDictionary *dict, NSString **err);
BOOL BQRestoreGestalt(NSString **err);
BOOL BQBackupExists(void);
NSString *BQBackupPath(void);
NSString *BQCreateGestaltBackup(BOOL initial, NSString **err);
BOOL BQImportGestaltBackup(NSData *data, NSString **identifier, NSString **err);
NSArray<NSDictionary *> *BQListGestaltBackups(void);
BOOL BQRestoreGestaltBackup(NSString *identifier, NSString **err);
NSData *BQReadGestaltBackupData(NSString *identifier, NSString **err);
BOOL BQDeleteGestaltBackup(NSString *identifier, NSString **err);
NSData *BQReadGestaltRawData(NSString **err);
BOOL BQInPlaceWrite(void);
void BQSetInPlaceWrite(BOOL on);
NSString *BQMobileGestaltPath(void);

// ---- Accessible Filesystem Explorer & Editor ------------------------------
NSArray<NSDictionary *> *BQAccessibleRoots(void);
NSArray<NSDictionary *> *BQListDirectory(NSString *path, NSString **err);
NSData *BQReadFileAtPath(NSString *path, NSString **err);
BOOL BQWriteFileAtPath(NSString *path, NSData *data, NSString **err);
BOOL BQDeleteFileAtPath(NSString *path, NSString **err);
BOOL BQCreateDirectoryAtPath(NSString *path, NSString **err);

// ---- PosterBoard -----------------------------------------------------------
NSString *BQFindPosterBoardContainer(NSString **err);
BOOL BQApplyTendies(NSURL *url, int *count, NSString **err);
BOOL BQResetPosterBoard(NSString **err);
BOOL BQOpenPosterBoard(void);
NSString *BQPosterBoardDescriptorsPath(NSString *ext);
NSArray<NSString *> *BQPosterBoardExtensions(void);

// ---- respring (NeoSpring / WebKit) ----------------------------------------
void BQRespring(void);

// Writes DeviceBrand into the verified CacheData layout, retaining the original backup.
BOOL BQSetHermesEnabled(BOOL enabled, NSString **err);
BOOL BQGetHermesEnabled(BOOL *enabled, NSString **err);
BOOL BQSetUltraFacesEnabled(BOOL enabled, NSString **err);
BOOL BQGetUltraFacesEnabled(BOOL *enabled, NSString **err);
BOOL BQGetUltraFaceClass(NSInteger *screenClass, NSString **err);
BOOL BQSetUltraFaceClass(NSInteger screenClass, NSString **err);
BOOL BQSupportsLargerUltraFaceLayout(void);

// Reads whether the respective capability overrides are recorded as enabled.
BOOL BQGetAODSupport(BOOL *enabled, NSString **err);
BOOL BQGetAODSecondsSupport(BOOL *enabled, NSString **err);
BOOL BQGetActionButton(BOOL *enabled, NSString **err);
BOOL BQGetDoubleTap(BOOL *enabled, NSString **err);
BOOL BQGetDepthCapability(BOOL *enabled, NSString **err);
BOOL BQGetAbsoluteAltimeter(BOOL *enabled, NSString **err);
BOOL BQGetAlwaysOnCompass(BOOL *enabled, NSString **err);
BOOL BQGetAODVibrancy(BOOL *enabled, NSString **err);
BOOL BQGetWatchKeyboard(BOOL *enabled, NSString **err);
BOOL BQGetPeriodicALSUpdates(BOOL *enabled, NSString **err);
BOOL BQGetRaiseToSpeak(BOOL *enabled, NSString **err);
BOOL BQGetContinuousHeartRate(BOOL *enabled, NSString **err);
BOOL BQGetCompassOrienteering(BOOL *enabled, NSString **err);
BOOL BQGetEnvironmentalDosimetry(BOOL *enabled, NSString **err);
BOOL BQGetBatteryInformation(BOOL *enabled, NSString **err);
BOOL BQGetAlwaysListening(BOOL *enabled, NSString **err);
BOOL BQGetRotateToWake(BOOL *enabled, NSString **err);
BOOL BQGetSwimmingWorkouts(BOOL *enabled, NSString **err);
BOOL BQGetWatchSpeakerPlayback(BOOL *enabled, NSString **err);

// Updates the corresponding CacheExtra capability overrides.
BOOL BQSetAODSupport(BOOL enabled, NSString **err);
BOOL BQSetAODSecondsSupport(BOOL enabled, NSString **err);
BOOL BQSetActionButton(BOOL enabled, NSString **err);
BOOL BQSetDoubleTap(BOOL enabled, NSString **err);
BOOL BQSetDepthCapability(BOOL enabled, NSString **err);
BOOL BQSetAbsoluteAltimeter(BOOL enabled, NSString **err);
BOOL BQSetAlwaysOnCompass(BOOL enabled, NSString **err);
BOOL BQSetAODVibrancy(BOOL enabled, NSString **err);
BOOL BQSetWatchKeyboard(BOOL enabled, NSString **err);
BOOL BQSetPeriodicALSUpdates(BOOL enabled, NSString **err);
BOOL BQSetRaiseToSpeak(BOOL enabled, NSString **err);
BOOL BQSetContinuousHeartRate(BOOL enabled, NSString **err);
BOOL BQSetCompassOrienteering(BOOL enabled, NSString **err);
BOOL BQSetEnvironmentalDosimetry(BOOL enabled, NSString **err);
BOOL BQSetBatteryInformation(BOOL enabled, NSString **err);
BOOL BQSetAlwaysListening(BOOL enabled, NSString **err);
BOOL BQSetRotateToWake(BOOL enabled, NSString **err);
BOOL BQSetSwimmingWorkouts(BOOL enabled, NSString **err);
BOOL BQSetWatchSpeakerPlayback(BOOL enabled, NSString **err);

// watchOS Intelligence / regional override fields. These fields are stored in
// CacheExtra and are intentionally separate from the existing watch hardware
// capability switches. Their effect depends on the watchOS build and services.
BOOL BQGetAppleIntelligence(BOOL *enabled, NSString **err);
BOOL BQGetOnDeviceSiri(BOOL *enabled, NSString **err);
BOOL BQGetAudioIntelligence(BOOL *enabled, NSString **err);
BOOL BQSetAppleIntelligence(BOOL enabled, NSString **err);
BOOL BQSetOnDeviceSiri(BOOL enabled, NSString **err);
BOOL BQSetAudioIntelligence(BOOL enabled, NSString **err);
// RegionCode is independent from the sales-region suffix. Passing a supported
// value updates only that field; sales-region writes update the existing
// suffix field(s), or create the current suffix field when neither is present.
NSString *BQGetRegionCode(NSString **err);
NSString *BQGetSalesRegion(NSString **err);
BOOL BQSetRegionCode(NSString *code, NSString **err);
BOOL BQSetSalesRegion(NSString *suffix, NSString **err);

// Reported main-screen pixel dimensions in CacheExtra. Passing zero for both
// dimensions restores the original values (including absent fields) from backup.
BOOL BQGetScreenResolution(NSInteger *width, NSInteger *height, BOOL *overridden, NSString **err);
BOOL BQSetScreenResolution(NSInteger width, NSInteger height, NSString **err);

