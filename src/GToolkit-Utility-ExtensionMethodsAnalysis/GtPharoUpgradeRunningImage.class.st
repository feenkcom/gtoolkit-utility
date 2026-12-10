"
I am the running GT image. My snapshot is computed in process with the same script as the base images, and recomputed each time; the cached file (gt-image/snapshot-v<format version>.tsv) is reused only when reusesCache is set (the real-run examples). Examples set their own snapshotFile, out of the real analysis folder.
"
Class {
	#name : #GtPharoUpgradeRunningImage,
	#superclass : #GtPharoUpgradeImage,
	#instVars : [
		'classNames',
		'snapshotFile',
		'reusesCache'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeRunningImage class >> current [
	^ self new label: 'GT image (' , SystemVersion current printString , ')'
]

{ #category : #'instance creation' }
GtPharoUpgradeRunningImage class >> currentReusingCache [
	"For inspection and the <noTest> examples only: a real report must recompute the snapshot, because the image changes while it lives"

	^ self current
		reusesCache: true;
		yourself
]

{ #category : #'instance creation' }
GtPharoUpgradeRunningImage class >> forClassNames: aCollection [
	^ self new
		label: 'GT image (classes ' , (', ' join: aCollection) , ')';
		classNames: aCollection;
		yourself
]

{ #category : #accessing }
GtPharoUpgradeRunningImage >> classNames: aCollection [
	classNames := aCollection
]

{ #category : #'cleaning up' }
GtPharoUpgradeRunningImage >> cleanUp [
	| removed |
	removed := {self snapshotFile.
			GtPharoUpgradeScripts doneFileOf: self snapshotFile.
			GtPharoUpgradeScripts errorFileOf: self snapshotFile}
			select: [ :each | each exists ].
	removed do: [ :each | each delete ].
	^ removed
]

{ #category : #querying }
GtPharoUpgradeRunningImage >> codeQueryFor: someMethodRecords [
	| methods |
	methods := Dictionary new.
	someMethodRecords
		do: [ :each | 
			(self compiledMethodOf: each)
				ifNotNil: [ :aMethod | methods at: each key put: aMethod ] ].
	^ GtPharoUpgradeCodeQuery forCompiledMethods: methods
]

{ #category : #querying }
GtPharoUpgradeRunningImage >> compiledMethodOf: aMethodRecord [
	^ aMethodRecord compiledMethodInThisImage
]

{ #category : #snapshot }
GtPharoUpgradeRunningImage >> computeSnapshot [
	(self reusesCache and: [ GtPharoUpgradeScripts isComplete: self snapshotFile ])
		ifFalse: [ GtPharoUpgradeScripts
				evaluateInThisImage: GtPharoUpgradeScripts snapshotScriptSource
				with: {self snapshotFile fullName.
						classNames} ].
	GtPharoUpgradeScripts
		checkOutput: self snapshotFile
		of: 'The snapshot script in ' , self label.
	^ GtPharoUpgradeSnapshot fromFile: self snapshotFile label: self label
]

{ #category : #private }
GtPharoUpgradeRunningImage >> evaluateScript: aScriptSource named: aName arguments: anArray producing: anOutputFile [
	^ GtPharoUpgradeScripts evaluateInThisImage: aScriptSource with: anArray
]

{ #category : #actions }
GtPharoUpgradeRunningImage >> recompute [
	snapshot := nil.
	sources := nil
]

{ #category : #accessing }
GtPharoUpgradeRunningImage >> reusesCache [
	^ reusesCache = true
]

{ #category : #accessing }
GtPharoUpgradeRunningImage >> reusesCache: aBoolean [
	reusesCache := aBoolean
]

{ #category : #accessing }
GtPharoUpgradeRunningImage >> runFolder [
	^ self snapshotFile parent
]

{ #category : #accessing }
GtPharoUpgradeRunningImage >> snapshotFile [
	^ snapshotFile
		ifNil: [ snapshotFile := (FileLocator localDirectory / 'analysis-extension-methods'
					/ 'upgrade-impact' / 'gt-image') ensureCreateDirectory
					/ ((classNames ifNil: [ 'snapshot-v' ] ifNotNil: [ 'snapshot-classes-v' ])
							, GtPharoUpgradeScripts snapshotFormatVersion printString , '.tsv') ]
]

{ #category : #accessing }
GtPharoUpgradeRunningImage >> snapshotFile: aFileReference [
	"For examples: keeps their files out of the real analysis folder"

	snapshotFile := aFileReference
]

{ #category : #views }
GtPharoUpgradeRunningImage >> summaryItems [
	^ super summaryItems
		, {'Snapshot file' -> self snapshotFile.
				'Reuses a complete cached snapshot' -> self reusesCache.
				'Classes' -> (classNames ifNil: [ 'all' ])}
]
