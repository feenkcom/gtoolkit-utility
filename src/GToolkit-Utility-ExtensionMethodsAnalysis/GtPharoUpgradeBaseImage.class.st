"
I am a Pharo base image on disk, run headless (never saved). Snapshots and fetched sources are cached in a folder per build and sha.
I find my image by its sha under my root folder and its subfolders. ensureDownloaded downloads and unzips my archive from files.pharo.org into my download folder (pharo<major>-<build>) when no image with my sha is there; fromUrl: reads major, build and sha from an archive URL or name. cleanUp deletes a downloaded image and my cache files, but not an image placed elsewhere nor a tracking file (.ston).
"
Class {
	#name : #GtPharoUpgradeBaseImage,
	#superclass : #GtPharoUpgradeImage,
	#instVars : [
		'major',
		'build',
		'sha',
		'imageFile',
		'rootFolder',
		'timeout',
		'lastRunInfo',
		'downloader'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeBaseImage class >> build: anInteger sha: aString [
	^ self new
		build: anInteger;
		sha: (aString first: (10 min: aString size));
		yourself
]

{ #category : #accessing }
GtPharoUpgradeBaseImage class >> defaultRootFolder [
	^ FileLocator localDirectory / 'analysis-extension-methods'
]

{ #category : #'instance creation' }
GtPharoUpgradeBaseImage class >> forCurrentImage [
	^ self
		major: SystemVersion current major
		build: SystemVersion current build
		sha: SystemVersion current commitHash
]

{ #category : #'instance creation' }
GtPharoUpgradeBaseImage class >> fromUrl: anArchiveUrlOrName [
	"A files.pharo.org archive URL or name, such as https://files.pharo.org/image/130/Pharo13.0-SNAPSHOT.build.755.sha.942a2dff5c.arch.64bit.zip"

	| matcher |
	matcher := 'Pharo(\d+)\.0-SNAPSHOT\.build\.(\d+)\.sha\.([0-9a-f]+)' asRegex.
	(matcher search: anArchiveUrlOrName)
		ifFalse: [ ^ self
				error: 'Not the name of a Pharo base image archive: ' , anArchiveUrlOrName ].
	^ self
		major: (matcher subexpression: 2) asNumber
		build: (matcher subexpression: 3) asNumber
		sha: (matcher subexpression: 4)
]

{ #category : #'instance creation' }
GtPharoUpgradeBaseImage class >> major: aMajorInteger build: aBuildInteger sha: aString [
	^ (self build: aBuildInteger sha: aString)
		major: aMajorInteger;
		yourself
]

{ #category : #downloading }
GtPharoUpgradeBaseImage >> archiveName [
	^ 'Pharo' , self major printString , '.0-SNAPSHOT.build.' , build printString
		, '.sha.' , sha , '.arch.64bit.zip'
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> build [
	^ build
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> build: anInteger [
	build := anInteger
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> cacheFolder [
	^ self rootFolder / 'upgrade-impact'
		/ ('build' , build printString , '-' , sha)
]

{ #category : #'cleaning up' }
GtPharoUpgradeBaseImage >> cleanUp [
	^ self removeDownload , self removeCache
]

{ #category : #private }
GtPharoUpgradeBaseImage >> computeSnapshot [
	(GtPharoUpgradeScripts isComplete: self snapshotFile)
		ifFalse: [ self
				runScript: GtPharoUpgradeScripts snapshotScriptSource
				named: 'snapshot'
				arguments: {self snapshotFile fullName.
						nil}
				producing: self snapshotFile ].
	GtPharoUpgradeScripts
		checkOutput: self snapshotFile
		of: 'The snapshot script in ' , self label.
	^ GtPharoUpgradeSnapshot fromFile: self snapshotFile label: self label
]

{ #category : #downloading }
GtPharoUpgradeBaseImage >> downloadFolder [
	"Where ensureDownloaded puts the image; cleanUp removes images only from there"

	^ self rootFolder
		/ ('pharo' , self major printString , '-' , build printString)
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> downloadUrl [
	^ 'https://files.pharo.org/image/' , self major printString , '0/'
		, self archiveName
]

{ #category : #downloading }
GtPharoUpgradeBaseImage >> downloader [
	^ downloader
		ifNil: [ [ :aUrl :aFolder | 
			ZnClient new
				url: aUrl;
				signalProgress: true;
				downloadTo: aFolder ] ]
]

{ #category : #downloading }
GtPharoUpgradeBaseImage >> downloader: aBlock [
	"A block of the archive URL and the folder that puts the archive in the folder; the examples write one instead of downloading"

	downloader := aBlock
]

{ #category : #downloading }
GtPharoUpgradeBaseImage >> ensureDownloaded [
	"Downloads and unzips the image when none with my sha is on disk. A cached snapshot is not enough: run 2 and the compile check run in the image"

	| archive zip |
	self imageFileOrNil ifNotNil: [ ^ self ].
	self downloadFolder ensureCreateDirectory.
	archive := self downloadFolder / self archiveName.
	self downloader value: self downloadUrl value: self downloadFolder.
	zip := ZipArchive new readFrom: archive.
	[ zip extractAllTo: self downloadFolder ] ensure: [ zip close ].
	archive ensureDelete.
	self imageFileOrNil
		ifNil: [ self
				error: 'Downloaded ' , self archiveName , ' but it has no image with sha ' , sha ].
	^ self
]

{ #category : #private }
GtPharoUpgradeBaseImage >> evaluateScript: aScriptSource named: aName arguments: anArray producing: anOutputFile [
	^ self
		runScript: aScriptSource
		named: aName
		arguments: anArray
		producing: anOutputFile
]

{ #category : #private }
GtPharoUpgradeBaseImage >> failureOf: aProcess named: aName [
	^ 'Running the ' , aName , ' script in ' , self imageFile fullName
		, ' failed (exit code ' , aProcess exitCode printString , '). stderr: '
		, (aProcess stderr asString truncateTo: 2000) , ' stdout: '
		, (aProcess stdout asString truncateTo: 2000)
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> imageFile [
	^ self imageFileOrNil
		ifNil: [ self
				error: 'No base image for build ' , build printString , ' sha ' , sha , ' under '
						, self rootFolder fullName
						, ' (searched the folder and its subfolders). Send ensureDownloaded, or download and unzip '
						, self downloadUrl , ' there.' ]
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> imageFile: aFileReference [
	imageFile := aFileReference asFileReference
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> imageFileOrNil [
	| found |
	imageFile
		ifNotNil: [ ^ imageFile exists ifTrue: [ imageFile ] ifFalse: [ nil ] ].
	self rootFolder exists ifFalse: [ ^ nil ].
	found := self imageFilesWithSha.
	found size > 1
		ifTrue: [ self
				error: 'Several base images match sha ' , sha , ': '
						, (', ' join: (found collect: [ :each | each fullName ]))
						, '. Give one with imageFile:' ].
	^ found ifEmpty: [ nil ] ifNotEmpty: [ imageFile := found first ]
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> imageFilesWithSha [
	^ {self rootFolder}
		, (self rootFolder directories
				reject: [ :each | each basename = 'upgrade-impact' ])
		flatCollect: [ :aFolder | 
			aFolder files
				select: [ :each | each extension = 'image' and: [ each basename includesSubstring: sha ] ] ]
]

{ #category : #testing }
GtPharoUpgradeBaseImage >> isAvailable [
	^ self imageFileOrNil notNil
		or: [ GtPharoUpgradeScripts isComplete: self snapshotFile ]
]

{ #category : #downloading }
GtPharoUpgradeBaseImage >> isDownloaded [
	^ self imageFileOrNil
		ifNil: [ false ]
		ifNotNil: [ :aFile | aFile parent = self downloadFolder ]
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> label [
	^ label ifNil: [ 'Pharo base build ' , build printString , ' (' , sha , ')' ]
]

{ #category : #views }
GtPharoUpgradeBaseImage >> lastRunDescription [
	^ lastRunInfo
		ifNil: [ 'none in this session' ]
		ifNotNil: [ :anInfo | 
			(anInfo at: #script) , ': exit code ' , (anInfo at: #exitCode) printString
				, ' in ' , (anInfo at: #duration) printString ]
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> lastRunInfo [
	^ lastRunInfo
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> major [
	^ major ifNil: [ SystemVersion current major ]
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> major: anInteger [
	major := anInteger
]

{ #category : #actions }
GtPharoUpgradeBaseImage >> recompute [
	GtPharoUpgradeScripts deleteOutput: self snapshotFile.
	snapshot := nil.
	sources := nil
]

{ #category : #private }
GtPharoUpgradeBaseImage >> recordRunOf: aProcess named: aName started: aDateAndTime [
	lastRunInfo := Dictionary new
			at: #script put: aName;
			at: #duration put: DateAndTime now - aDateAndTime;
			at: #exitCode put: aProcess exitCode;
			at: #stdout put: aProcess stdout;
			at: #stderr put: aProcess stderr;
			yourself
]

{ #category : #'cleaning up' }
GtPharoUpgradeBaseImage >> removeCache [
	"The files of runs 1-3; a tracking file of the Port workbench (.ston) stays"

	| removed |
	self cacheFolder exists ifFalse: [ ^ #() ].
	removed := self cacheFolder files reject: [ :each | each extension = 'ston' ].
	removed do: [ :each | each ensureDelete ].
	self cacheFolder hasChildren ifFalse: [ self cacheFolder delete ].
	^ removed asArray
]

{ #category : #'cleaning up' }
GtPharoUpgradeBaseImage >> removeDownload [
	| folder |
	self isDownloaded ifFalse: [ ^ #() ].
	folder := self downloadFolder.
	folder ensureDeleteAll.
	imageFile := nil.
	^ {folder}
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> rootFolder [
	^ rootFolder ifNil: [ rootFolder := self class defaultRootFolder ]
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> rootFolder: aFileReference [
	rootFolder := aFileReference asFileReference
]

{ #category : #private }
GtPharoUpgradeBaseImage >> run: aProcess named: aName [
	[ aProcess runAndSignal ]
		on: Error
		do: [ :e | 
			self
				error: 'Could not start ' , aProcess command , ' on ' , self imageFile fullName , ': '
						, e messageText asString ].
	(aProcess waitTimeoutMilliseconds: self timeout asMilliSeconds)
		ifTrue: [ aProcess kill.
			self
				error: 'Running the ' , aName , ' script in ' , self imageFile fullName
						, ' timed out after ' , self timeout printString ]
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> runFolder [
	^ self cacheFolder
]

{ #category : #private }
GtPharoUpgradeBaseImage >> runScript: aScriptSource named: aName arguments: anArray producing: anOutputFile [
	| process started |
	anOutputFile asFileReference ensureDelete.
	process := self
			subprocessEvaluating: (GtPharoUpgradeScripts
					headlessExpressionForScriptFile: (self writeScript: aScriptSource named: aName)
					arguments: anArray).
	started := DateAndTime now.
	self run: process named: aName.
	self
		recordRunOf: process
		named: aName
		started: started.
	(process isSuccess and: [ anOutputFile asFileReference exists ])
		ifFalse: [ self error: (self failureOf: process named: aName) ].
	^ anOutputFile
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> sha [
	^ sha
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> sha: aString [
	sha := aString
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> snapshotFile [
	^ self cacheFolder
		/ ('snapshot-v' , GtPharoUpgradeScripts snapshotFormatVersion printString , '.tsv')
]

{ #category : #private }
GtPharoUpgradeBaseImage >> subprocessEvaluating: anExpression [
	^ GtSubprocessWithInMemoryOutput new
		command: GtVirtualMachine instance headlessExecutable resolve fullName;
		arguments: {self imageFile fullName.
				'eval'.
				anExpression};
		workingDirectory: self imageFile parent fullName;
		terminateOnShutdown;
		yourself
]

{ #category : #views }
GtPharoUpgradeBaseImage >> summaryItems [
	^ super summaryItems
		, {'Image file'
					-> (self imageFileOrNil
							ifNil: [ 'missing: send ensureDownloaded (downloads ' , self downloadUrl , ')' ]).
				'Cached snapshot' -> self snapshotFile.
				'Cached snapshot is complete'
					-> (GtPharoUpgradeScripts isComplete: self snapshotFile).
				'Last headless run' -> self lastRunDescription}
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> timeout [
	^ timeout ifNil: [ 5 minutes ]
]

{ #category : #accessing }
GtPharoUpgradeBaseImage >> timeout: aDuration [
	timeout := aDuration
]

{ #category : #private }
GtPharoUpgradeBaseImage >> writeScript: aScriptSource named: aName [
	| scriptFile |
	self cacheFolder ensureCreateDirectory.
	scriptFile := self cacheFolder / (aName , '-script.st').
	scriptFile ensureDelete.
	scriptFile writeStreamDo: [ :s | s nextPutAll: aScriptSource ].
	^ scriptFile
]
