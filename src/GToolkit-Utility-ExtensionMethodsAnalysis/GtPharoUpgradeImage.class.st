"
I am an image the upgrade analysis compares: I answer my snapshot and the sources of given method keys. Subclasses: a base image run headless, the running GT image, an in-memory image for examples.
"
Class {
	#name : #GtPharoUpgradeImage,
	#superclass : #Object,
	#instVars : [
		'label',
		'snapshot',
		'sources'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'cleaning up' }
GtPharoUpgradeImage >> cleanUp [
	"The files I wrote or downloaded; I keep what I computed in memory"

	^ #()
]

{ #category : #querying }
GtPharoUpgradeImage >> codeQueryFor: someMethodRecords [
	^ self subclassResponsibility
]

{ #category : #'compile check' }
GtPharoUpgradeImage >> compileResultsFor: aRequest [
	"Run 3: aRequest holds the GT sources to compile and the slots GT declares"

	^ self
		resultOfScript: GtPharoUpgradeScripts compileCheckScriptSource
		named: 'compile'
		input: (STON toString: aRequest)
]

{ #category : #accessing }
GtPharoUpgradeImage >> compiledMethodOf: aMethodRecord [
	"Only the running image has compiled methods"

	^ nil
]

{ #category : #private }
GtPharoUpgradeImage >> computeSnapshot [
	^ self subclassResponsibility
]

{ #category : #sources }
GtPharoUpgradeImage >> ensureSourcesForKeys: aCollectionOfKeys [
	| missing |
	missing := (aCollectionOfKeys
			reject: [ :each | self sources includesKey: each ]) asSet asArray.
	missing ifEmpty: [ ^ self ].
	(self fetchSourcesForKeys: missing)
		keysAndValuesDo: [ :aKey :aSource | self sources at: aKey put: aSource ].
	missing do: [ :each | self sources at: each ifAbsentPut: [ nil ] ]
]

{ #category : #scripts }
GtPharoUpgradeImage >> evaluateScript: aScriptSource named: aName arguments: anArray producing: anOutputFile [
	^ self subclassResponsibility
]

{ #category : #sources }
GtPharoUpgradeImage >> fetchSourcesForKeys: aCollectionOfKeys [
	^ self
		sourcesFromScriptResult: (self
				resultOfScript: GtPharoUpgradeScripts sourcesScriptSource
				named: 'sources'
				input: ((String with: Character lf)
						join: (self keyLinesFor: aCollectionOfKeys)))
]

{ #category : #views }
GtPharoUpgradeImage >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summary';
		priority: 1;
		question: 'Where does the snapshot of this image come from, and what has been computed?';
		items: [ self summaryItems ];
		column: 'Item' text: [ :each | each key ];
		column: 'Value' text: [ :each | each value gtDisplayString ];
		send: [ :each | each value ]
]

{ #category : #testing }
GtPharoUpgradeImage >> isMajorUpgradeTo: aNewBase [
	^ self major notNil
		and: [ aNewBase major notNil and: [ self major ~= aNewBase major ] ]
]

{ #category : #sources }
GtPharoUpgradeImage >> keyLinesFor: aCollectionOfKeys [
	^ aCollectionOfKeys
		collect: [ :aKey | 
			| parts className isMeta |
			parts := aKey splitOn: '>>#'.
			className := parts first.
			isMeta := className endsWith: ' class'.
			isMeta ifTrue: [ className := className allButLast: 6 ].
			className , String tab , (isMeta ifTrue: [ '1' ] ifFalse: [ '0' ])
				, String tab , parts second ]
]

{ #category : #accessing }
GtPharoUpgradeImage >> label [
	^ label ifNil: [ self class name ]
]

{ #category : #accessing }
GtPharoUpgradeImage >> label: aString [
	label := aString
]

{ #category : #accessing }
GtPharoUpgradeImage >> major [
	"nil when the Pharo version of the image is unknown, as for fixtures"

	^ nil
]

{ #category : #printing }
GtPharoUpgradeImage >> printOn: aStream [
	aStream nextPutAll: self label
]

{ #category : #scripts }
GtPharoUpgradeImage >> resultOfScript: aScriptSource named: aName input: aString [
	"Runs a script that reads an input file and writes STON, and answers the STON object. The files are deleted after a successful read"

	| runName inputFile outputFile result |
	runName := GtPharoUpgradeScripts uniqueRunName: aName.
	self runFolder ensureCreateDirectory.
	inputFile := self runFolder / (runName , '-input.txt').
	outputFile := self runFolder / (runName , '.ston').
	inputFile writeStreamDo: [ :s | s nextPutAll: aString ].
	self
		evaluateScript: aScriptSource
		named: aName
		arguments: {inputFile fullName.
				outputFile fullName}
		producing: outputFile.
	GtPharoUpgradeScripts
		checkOutput: outputFile
		of: 'The ' , aName , ' script in ' , self label.
	result := STON fromString: outputFile contents.
	inputFile ensureDelete.
	GtPharoUpgradeScripts deleteOutput: outputFile.
	^ result
]

{ #category : #accessing }
GtPharoUpgradeImage >> runFolder [
	^ self subclassResponsibility
]

{ #category : #accessing }
GtPharoUpgradeImage >> snapshot [
	^ snapshot ifNil: [ snapshot := self computeSnapshot ]
]

{ #category : #accessing }
GtPharoUpgradeImage >> snapshot: aSnapshot [
	snapshot := aSnapshot
]

{ #category : #sources }
GtPharoUpgradeImage >> sourceAt: aKey [
	self ensureSourcesForKeys: {aKey}.
	^ self sources at: aKey ifAbsent: [ nil ]
]

{ #category : #accessing }
GtPharoUpgradeImage >> sources [
	^ sources ifNil: [ sources := Dictionary new ]
]

{ #category : #sources }
GtPharoUpgradeImage >> sourcesFromScriptResult: anArray [
	| result |
	result := Dictionary new.
	anArray
		do: [ :each | 
			result
				at: (GtPharoUpgradeMethodRecord
						keyForClassName: (each at: 1)
						isMeta: (each at: 2) = '1'
						selector: (each at: 3))
				put: (each at: 4) ].
	^ result
]

{ #category : #views }
GtPharoUpgradeImage >> summaryItems [
	^ {'Label' -> self label.
		'Snapshot' -> (snapshot ifNil: [ 'not computed yet' ]).
		'Sources fetched (run 2)' -> self sources size}
]
