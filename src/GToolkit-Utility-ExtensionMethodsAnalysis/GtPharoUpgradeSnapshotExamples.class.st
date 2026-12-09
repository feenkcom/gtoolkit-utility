"
Examples of the scripts run in the GT image itself: the snapshot script on a few classes (run 1), the sources script (run 2) and the compile-check script on a scratch class without declarations (run 3), and of reading records. Their files go to the examples-scratch folder, not to the real analysis folder.
"
Class {
	#name : #GtPharoUpgradeSnapshotExamples,
	#superclass : #Object,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-Examples'
}

{ #category : #'examples - downloading' }
GtPharoUpgradeSnapshotExamples >> baseImageFromAnArchiveUrl [
	"A base image from the files.pharo.org URL or archive name the user has; its download URL is that URL again"

	<gtExample>
	| url image error |
	url := 'https://files.pharo.org/image/130/Pharo13.0-SNAPSHOT.build.755.sha.942a2dff5c.arch.64bit.zip'.
	image := GtPharoUpgradeBaseImage fromUrl: url.
	self assert: image major equals: 13.
	self assert: image build equals: 755.
	self assert: image sha equals: '942a2dff5c'.
	self assert: image downloadUrl equals: url.
	self
		assert: (GtPharoUpgradeBaseImage fromUrl: image archiveName) downloadUrl
		equals: url.
	error := [ GtPharoUpgradeBaseImage
			fromUrl: 'Pharo13.0-SNAPSHOT-64bit-942a2dff5c.image'.
		nil ] on: Error do: [ :e | e ].
	self assert: error notNil.
	^ image
]

{ #category : #'examples - downloading' }
GtPharoUpgradeSnapshotExamples >> cleanUpRemovesDownloadsAndCachesOnly [
	"cleanUp deletes a downloaded image and the cache files, but keeps a tracking file and an image placed elsewhere by hand"

	<gtExample>
	| image placed tracking removed |
	image := self fakeBaseImage.
	image
		downloader: (self fakeDownloaderFor: image counting: OrderedCollection new).
	image ensureDownloaded.
	self writeCacheOf: image complete: true.
	tracking := image cacheFolder / 'port-workbench.ston'.
	tracking writeStreamDo: [ :s | s nextPutAll: '{}' ].
	removed := image cleanUp.
	self assert: (removed includes: image downloadFolder).
	self assert: image downloadFolder exists not.
	self assert: image imageFileOrNil isNil.
	self assert: image snapshotFile exists not.
	self assert: tracking exists.
	placed := (GtPharoUpgradeBaseImage
			major: 13
			build: 2
			sha: 'beefcafe00')
			rootFolder: image rootFolder;
			yourself.
	(image rootFolder / 'mine') ensureCreateDirectory.
	image rootFolder / 'mine' / 'Pharo13.0-SNAPSHOT-64bit-beefcafe00.image'
		writeStreamDo: [ :s | s nextPutAll: 'image' ].
	self assert: placed isDownloaded not.
	self assert: placed cleanUp isEmpty.
	self assert: placed imageFileOrNil exists.
	image rootFolder ensureDeleteAll.
	^ removed
]

{ #category : #'examples - records' }
GtPharoUpgradeSnapshotExamples >> codeInGtOpensTheRunningMethod [
	"With the running image as GT image, the source views also open the method in this image and its local versions"

	<gtExample>
	| fixtures pointWithX gtImage report entry |
	fixtures := GtPharoUpgradeImpactExamples new.
	pointWithX := [ :f | 
		f
			class: #Point
			superclass: #Object
			package: 'Kernel'.
		f method: 'Point>>#x' source: 'x ^ 0' ].
	gtImage := GtPharoUpgradeRunningImage forClassNames: #(#Point).
	gtImage snapshotFile: self scratchFolder / 'snapshot-point.tsv'.
	report := GtPharoUpgradeImpactReportBuilder new
			oldBase: (fixtures imageLabeled: 'old base' with: {pointWithX});
			newBase: (fixtures imageLabeled: 'new base' with: {pointWithX});
			gtImage: gtImage;
			origin: fixtures origin;
			build.
	entry := (report footprint entriesAt: 'Point>>#x') first.
	self assert: entry compiledMethodInGt equals: Point >> #x.
	self assert: (entry sourceDiffFrom: #old to: #gt) fromText equals: 'x ^ 0'.
	self
		assert: (entry sourceDiffFrom: #old to: #gt) toText
		equals: (Point >> #x) sourceCode.
	GtPharoUpgradeScripts deleteOutput: gtImage snapshotFile.
	^ entry
]

{ #category : #'examples - scripts' }
GtPharoUpgradeSnapshotExamples >> compileCheckScriptInThisImage [
	"Run 3's script, run in this image on the scratch class GtPharoUpgradeCompileScratch and without declarations: nothing is installed or declared. It reports a parse error, an undeclared name, an unknown selector, and self and super sends the class does not understand, also inside a block"

	<gtExample>
	| image results byName undeclaredName |
	undeclaredName := #GtPharoUpgradeNoSuchGlobalForTheExample.
	image := GtPharoUpgradeRunningImage
			forClassNames: #(#GtPharoUpgradeCompileScratch).
	image snapshotFile: self scratchFolder / 'compile-check-snapshot.tsv'.
	results := [ image
			compileResultsFor: (Dictionary new
					at: 'declarations' put: #();
					at: 'methods'
						put: (#(#('good' 'good ^ self known') #('broken' 'broken ^ (') #('undeclared' 'undeclared ^ GtPharoUpgradeNoSuchGlobalForTheExample new') #('unknown' 'unknown ^ 3 gtPharoUpgradeNoSuchSelectorForTheExample') #('selfSend' 'selfSend ^ [ self gtPharoUpgradeNoSuchSelfSelector ] value') #('superSend' 'superSend ^ super gtPharoUpgradeNoSuchSuperSelector'))
								collect: [ :each | 
									{'GtPharoUpgradeCompileScratch'.
										'0'.
										each first.
										each last} ]);
					yourself) ]
			ensure: [ (Smalltalk globals at: #Undeclared ifAbsent: [ nil ])
					ifNotNil: [ :aDictionary | aDictionary removeKey: undeclaredName ifAbsent: [ nil ] ] ].
	byName := Dictionary new.
	results do: [ :each | byName at: (each at: 3) put: each ].
	self assert: ((byName at: 'good') at: 4) equals: 'ok'.
	self
		assert: (((byName at: 'good') allButFirst: 4) allSatisfy: [ :each | each isEmpty ]).
	self assert: ((byName at: 'broken') at: 4) equals: 'syntaxError'.
	self
		assert: (((byName at: 'undeclared') at: 5) collect: [ :each | each asString ]) asArray
		equals: {undeclaredName asString}.
	self
		assert: ((byName at: 'unknown') at: 6) asArray
		equals: #(#gtPharoUpgradeNoSuchSelectorForTheExample).
	self
		assert: ((byName at: 'selfSend') at: 7) asArray
		equals: #(#gtPharoUpgradeNoSuchSelfSelector).
	self
		assert: ((byName at: 'superSend') at: 8) asArray
		equals: #(#gtPharoUpgradeNoSuchSuperSelector).
	self assert: GtPharoUpgradeCompileScratch selectors asSet = #(#known) asSet.
	self assert: (Smalltalk globals includesKey: undeclaredName) not.
	self
		assert: (self scratchFolder files
				noneSatisfy: [ :each | each basename beginsWith: 'compile' ]).
	^ results
]

{ #category : #'examples - cache' }
GtPharoUpgradeSnapshotExamples >> completeCacheIsReused [
	<gtExample>
	| image snapshot |
	image := self writeCacheOf: self fakeBaseImage complete: true.
	self assert: image imageFileOrNil isNil.
	self assert: image isAvailable.
	snapshot := image snapshot.
	self assert: snapshot methods size equals: 2.
	image rootFolder ensureDeleteAll.
	^ snapshot
]

{ #category : #'examples - downloading' }
GtPharoUpgradeSnapshotExamples >> downloadPutsTheImageInItsOwnFolderOnce [
	"ensureDownloaded fetches and unzips the archive into pharo<major>-<build> when no image with the sha is on disk, deletes the archive, and does nothing the second time"

	<gtExample>
	| image urls |
	image := self fakeBaseImage.
	urls := OrderedCollection new.
	image downloader: (self fakeDownloaderFor: image counting: urls).
	self assert: image imageFileOrNil isNil.
	image ensureDownloaded.
	self assert: image imageFileOrNil parent equals: image downloadFolder.
	self assert: image downloadFolder basename equals: 'pharo13-1'.
	self assert: image isDownloaded.
	self assert: (image downloadFolder / image archiveName) exists not.
	image ensureDownloaded.
	self assert: urls asArray equals: {image downloadUrl}.
	image rootFolder ensureDeleteAll.
	^ image
]

{ #category : #'examples - locating images' }
GtPharoUpgradeSnapshotExamples >> downloadUrlFollowsTheMajorVersion [
	<gtExample>
	| url |
	url := (GtPharoUpgradeBaseImage
			major: 12
			build: 1500
			sha: 'abcdef0123') downloadUrl.
	self
		assert: url
		equals: 'https://files.pharo.org/image/120/Pharo12.0-SNAPSHOT.build.1500.sha.abcdef0123.arch.64bit.zip'.
	^ url
]

{ #category : #'examples - cache' }
GtPharoUpgradeSnapshotExamples >> errorMarkerIsReported [
	<gtExample>
	| image message |
	image := self writeCacheOf: self fakeBaseImage complete: false.
	(GtPharoUpgradeScripts errorFileOf: image snapshotFile)
		writeStreamDo: [ :s | s nextPutAll: 'ZeroDivide' ].
	message := [ GtPharoUpgradeScripts
			checkOutput: image snapshotFile
			of: 'The snapshot script'.
		nil ] on: Error do: [ :e | e messageText ].
	self assert: message equals: 'The snapshot script failed: ZeroDivide'.
	image rootFolder ensureDeleteAll.
	^ message
]

{ #category : #fixtures }
GtPharoUpgradeSnapshotExamples >> fakeBaseImage [
	^ (GtPharoUpgradeBaseImage
		major: 13
		build: 1
		sha: 'feedc0ffee')
		rootFolder: self temporaryRootFolder;
		yourself
]

{ #category : #'examples - downloading' }
GtPharoUpgradeSnapshotExamples >> fakeDownloaderFor: aBaseImage counting: aCollection [
	"Writes the archive files.pharo.org would answer, with an image named by the sha, and records each URL"

	^ [ :aUrl :aFolder | 
	| zip |
	aCollection add: aUrl.
	zip := ZipArchive new.
	zip
		addString: 'image'
		as: 'Pharo13.0-SNAPSHOT-64bit-' , aBaseImage sha , '.image'.
	zip
		addString: 'changes'
		as: 'Pharo13.0-SNAPSHOT-64bit-' , aBaseImage sha , '.changes'.
	zip writeToFile: aFolder / aBaseImage archiveName.
	zip close ]
]

{ #category : #examples }
GtPharoUpgradeSnapshotExamples >> groupOpensItsMethodsInGt [
	"With the running image as GT image, a group answers the methods of this image its items are about, as a GT method group; items on the same method give it once"

	<gtExample>
	| entries methods twice |
	entries := self codeInGtOpensTheRunningMethod sourceTable footprint entries.
	methods := entries compiledMethodsInGt.
	self assert: methods class equals: GtPharoCompiledMethodGroup.
	self assert: (methods includes: Point >> #x).
	twice := GtPharoUpgradeFootprintGroup
			withAll: entries asArray , entries asArray.
	self assert: twice compiledMethodsInGt size equals: methods size.
	^ methods
]

{ #category : #examples }
GtPharoUpgradeSnapshotExamples >> headlessExpression [
	<gtExample>
	| scriptFile outputFile expression |
	scriptFile := FileReference newTempFilePrefix: 'upgrade-script-' suffix: '.st'.
	outputFile := FileReference newTempFilePrefix: 'upgrade-output-' suffix: '.tsv'.
	expression := GtPharoUpgradeScripts
			headlessExpressionForScriptFile: scriptFile
			arguments: {outputFile fullName.
					nil}.
	self
		assert: expression
		equals: ('(Smalltalk compiler evaluate: {1} asFileReference contents) valueWithArguments: \{ {2}. nil \}'
				format: {scriptFile fullName printString.
						outputFile fullName printString}).
	^ expression
]

{ #category : #examples }
GtPharoUpgradeSnapshotExamples >> missingBaseImageError [
	<gtExample>
	| image error |
	image := GtPharoUpgradeBaseImage build: 1 sha: '0000000000'.
	image
		rootFolder: FileLocator localDirectory / 'analysis-extension-methods' / 'upgrade-impact'
				/ 'no-such-folder'.
	error := [ image imageFile.
		nil ] on: Error do: [ :e | e ].
	self assert: error notNil.
	self
		assert: (error messageText
				includesSubstring: 'Pharo13.0-SNAPSHOT.build.1.sha.0000000000').
	self assert: image isAvailable not.
	^ error messageText
]

{ #category : #'examples - locating images' }
GtPharoUpgradeSnapshotExamples >> oldReportBuilderDefaultsToThePharoBaseOfThisImage [
	<gtExample>
	| builder major |
	builder := GtExtensionMethodsBaseImageOverridesReportBuilder new.
	major := SystemVersion current major printString.
	self
		assert: (builder imageArchiveName beginsWith: 'Pharo' , major , '.0-SNAPSHOT.build.').
	self
		assert: builder imageUrl
		equals: 'https://files.pharo.org/image/' , major , '0/' , builder imageArchiveName.
	self assert: (builder imageName endsWith: '.image').
	^ builder
]

{ #category : #'examples - cache' }
GtPharoUpgradeSnapshotExamples >> partialCacheIsRejected [
	<gtExample>
	| image message |
	image := self writeCacheOf: self fakeBaseImage complete: false.
	self assert: image isAvailable not.
	message := [ image snapshot.
		nil ] on: Error do: [ :e | e messageText ].
	self
		assert: (message includesSubstring: 'No base image for build 1 sha feedc0ffee').
	image rootFolder ensureDeleteAll.
	^ message
]

{ #category : #examples }
GtPharoUpgradeSnapshotExamples >> patchArgumentIsRecorded [
	"Assumes GT patches Behavior: scanning all gtPharoPatch: pragmas of the image takes 0.5 s"

	<gtExample>
	| method snapshot record |
	method := Behavior methods
			detect: [ :each | (each hasPragmaNamed: #gtPharoPatch:) and: [ each isFromTrait not ] ].
	snapshot := (GtPharoUpgradeRunningImage
			forClassNames: {method methodClass name}) snapshot.
	record := snapshot
			methodAt: (GtPharoUpgradeMethodRecord
					keyForClassName: method methodClass name
					isMeta: false
					selector: method selector).
	self
		assert: record patchArgument
		equals: (method pragmaAt: #gtPharoPatch:) arguments first.
	self assert: record hasPatchPragma.
	^ record
]

{ #category : #'examples - cache' }
GtPharoUpgradeSnapshotExamples >> recomputeDeletesTheCache [
	<gtExample>
	| image |
	image := self writeCacheOf: self fakeBaseImage complete: true.
	image snapshot.
	image recompute.
	self assert: image snapshotFile exists not.
	self assert: (GtPharoUpgradeScripts doneFileOf: image snapshotFile) exists not.
	self assert: image isAvailable not.
	image rootFolder ensureDeleteAll.
	^ image
]

{ #category : #'examples - records' }
GtPharoUpgradeSnapshotExamples >> recordFindsItsMethodInThisImage [
	<gtExample>
	| record missing |
	record := GtPharoUpgradeMethodRecord
			fromFields: #('Point' '1' 'x:y:' 'Kernel' 'instance creation' '0' '60-123456-789012').
	self assert: record compiledMethodInThisImage equals: Point class >> #x:y:.
	missing := GtPharoUpgradeMethodRecord
			fromFields: #('Point' '0' 'gtNoSuchSelector' 'Kernel' 'accessing' '0' '1-2-3').
	self assert: missing compiledMethodInThisImage isNil.
	^ record
]

{ #category : #'examples - records' }
GtPharoUpgradeSnapshotExamples >> recordFromLine [
	<gtExample>
	| snapshot record |
	snapshot := GtPharoUpgradeSnapshot new.
	snapshot readFromString: self snapshotLines.
	record := snapshot methodAt: 'Point class>>#x:y:'.
	self assert: record isMeta.
	self assert: record protocol equals: #'instance creation'.
	self assert: record sourceKey equals: '60-123456-789012'.
	self assert: record patchArgument isNil.
	self
		assert: (snapshot methodAt: 'Socket>>#listenOn:backlogSize:') patchArgument
		equals: #Pharo.
	self assert: (snapshot methodAt: 'Socket>>#listenOn:backlogSize:') isExtension.
	self assert: (snapshot classAt: #Point) instanceSlots equals: '#x #y'.
	self assert: (snapshot classAt: #Point) tagName equals: #BasicObjects.
	self assert: snapshot majorVersion equals: 13.
	self
		assert: snapshot errors asArray
		equals: #('Broken MessageNotUnderstood: #foo').
	^ snapshot
]

{ #category : #'examples - scripts' }
GtPharoUpgradeSnapshotExamples >> scratchFolder [
	^ (FileLocator localDirectory / 'analysis-extension-methods'
		/ 'examples-scratch') ensureCreateDirectory
]

{ #category : #'examples - locating images' }
GtPharoUpgradeSnapshotExamples >> severalImagesWithTheShaAreAnError [
	<gtExample>
	| image message |
	image := self fakeBaseImage.
	image rootFolder / 'Pharo-feedc0ffee.image'
		writeStreamDo: [ :s | s nextPutAll: 'x' ].
	(image rootFolder / 'other') ensureCreateDirectory / 'Pharo-feedc0ffee.image'
		writeStreamDo: [ :s | s nextPutAll: 'x' ].
	message := [ image imageFileOrNil.
		nil ] on: Error do: [ :e | e messageText ].
	self assert: (message beginsWith: 'Several base images match sha feedc0ffee').
	image rootFolder ensureDeleteAll.
	^ message
]

{ #category : #fixtures }
GtPharoUpgradeSnapshotExamples >> snapshotLines [
	^ String lf
		join: {'V' , String tab , 'Pharo-13.1.0+SNAPSHOT.build.750'.
				'P' , String tab , 'Kernel'.
				'C' , String tab
					, (String tab
							join: #('Point' '0' 'Object' '#x #y' '' '' '' '{} / {}' 'Kernel' 'BasicObjects')).
				'M' , String tab
					, (String tab
							join: #('Point' '1' 'x:y:' 'Kernel' 'instance creation' '0' '60-123456-789012' '')).
				'M' , String tab
					, (String tab
							join: #('Socket' '0' 'listenOn:backlogSize:' 'GToolkit-Utility-File' '*GToolkit-Utility-File' '1' '90-345678-901234' 'Pharo')).
				'E' , String tab , 'Broken' , String tab , 'MessageNotUnderstood: #foo'}
]

{ #category : #'examples - script' }
GtPharoUpgradeSnapshotExamples >> snapshotOfFewClassesInThisImage [
	<gtExample>
	| image snapshot traitUser |
	traitUser := (TComparable users detect: [ :each | each isClass ]) name.
	image := GtPharoUpgradeRunningImage
			forClassNames: {#Point.
					traitUser.
					#TComparable}.
	image
		snapshotFile: self scratchFolder ensureCreateDirectory / 'snapshot-classes.tsv'.
	snapshot := image snapshot.
	self assert: (GtPharoUpgradeScripts isComplete: image snapshotFile).
	self assert: snapshot errors isEmpty.
	self assert: (snapshot methodAt: 'Point>>#x') packageName equals: #Kernel.
	self
		assert: ((snapshot methodAt: 'Point>>#x') sourceKey splitOn: $-) size
		equals: 3.
	self assert: (snapshot classAt: #Point) instanceSlots equals: '#x #y'.
	self assert: (snapshot classAt: #TComparable) isTrait.
	self
		assert: (snapshot methods values
				allSatisfy: [ :each | 
					| class |
					class := Smalltalk globals at: each className.
					each isMeta ifTrue: [ class := class classSide ].
					(class compiledMethodAt: each selector) origin == class ]).
	^ snapshot
]

{ #category : #examples }
GtPharoUpgradeSnapshotExamples >> sourcesScriptInThisImage [
	<gtExample>
	| image sources |
	image := GtPharoUpgradeRunningImage forClassNames: #(#Point).
	sources := image
			fetchSourcesForKeys: #('Point>>#x' 'Point class>>#x:y:' 'Point>>#doesNotExistForSure').
	self assert: (sources at: 'Point>>#x') equals: (Point >> #x) sourceCode.
	self
		assert: (sources at: 'Point class>>#x:y:')
		equals: (Point class >> #x:y:) sourceCode.
	self assert: (sources at: 'Point>>#doesNotExistForSure') isNil.
	^ sources
]

{ #category : #fixtures }
GtPharoUpgradeSnapshotExamples >> temporaryRootFolder [
	^ (FileLocator localDirectory / 'analysis-extension-methods'
		/ 'upgrade-impact-examples' / (GtPharoUpgradeScripts uniqueRunName: 'root'))
		ensureCreateDirectory
]

{ #category : #fixtures }
GtPharoUpgradeSnapshotExamples >> writeCacheOf: aBaseImage complete: aBoolean [
	aBaseImage cacheFolder ensureCreateDirectory.
	aBaseImage snapshotFile
		writeStreamDo: [ :s | s nextPutAll: self snapshotLines ].
	aBoolean
		ifTrue: [ (GtPharoUpgradeScripts doneFileOf: aBaseImage snapshotFile)
				writeStreamDo: [ :s | s nextPutAll: 'done' ] ].
	^ aBaseImage
]
