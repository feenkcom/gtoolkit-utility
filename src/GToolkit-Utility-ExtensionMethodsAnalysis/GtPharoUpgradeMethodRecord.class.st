"
I am one local method of a snapshot: its key (class name, side, selector), package, protocol, extension flag, source key (size and two hashes) and gtPharoPatch: argument (nil when none).
"
Class {
	#name : #GtPharoUpgradeMethodRecord,
	#superclass : #Object,
	#instVars : [
		'className',
		'isMeta',
		'selector',
		'packageName',
		'protocol',
		'isExtension',
		'sourceKey',
		'patchArgument'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #keys }
GtPharoUpgradeMethodRecord class >> classNameOfKey: aMethodKey [
	^ ((aMethodKey copyUpToSubstring: '>>') withoutSuffix: ' class') asSymbol
]

{ #category : #'instance creation' }
GtPharoUpgradeMethodRecord class >> fromFields: anArray [
	^ self new
		className: (anArray at: 1) asSymbol;
		isMeta: (anArray at: 2) = '1';
		selector: (anArray at: 3) asSymbol;
		packageName: (anArray at: 4) asSymbol;
		protocol: (anArray at: 5) asSymbol;
		isExtension: (anArray at: 6) = '1';
		sourceKey: (anArray at: 7);
		patchArgument: ((anArray at: 8 ifAbsent: [ '' ])
				ifEmpty: [ nil ]
				ifNotEmpty: [ :s | s asSymbol ]);
		yourself
]

{ #category : #keys }
GtPharoUpgradeMethodRecord class >> isMethodKey: aKey [
	^ aKey isString and: [ aKey includesSubstring: '>>#' ]
]

{ #category : #keys }
GtPharoUpgradeMethodRecord class >> keyForClassName: aClassName isMeta: aBoolean selector: aSelector [
	^ String
		streamContents: [ :s | 
			s nextPutAll: aClassName.
			aBoolean ifTrue: [ s nextPutAll: ' class' ].
			s
				nextPutAll: '>>#';
				nextPutAll: aSelector ]
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> className [
	^ className
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> className: aSymbol [
	className := aSymbol
]

{ #category : #querying }
GtPharoUpgradeMethodRecord >> compiledMethodInThisImage [
	| class |
	class := Smalltalk globals at: className ifAbsent: [ ^ nil ].
	class isBehavior ifFalse: [ ^ nil ].
	isMeta ifTrue: [ class := class classSide ].
	^ class compiledMethodAt: selector ifAbsent: [ nil ]
]

{ #category : #views }
GtPharoUpgradeMethodRecord >> gtCodeInGtFor: aView [
	<gtView>
	| method |
	method := self compiledMethodInThisImage.
	method ifNil: [ ^ aView empty ].
	^ aView forward
		title: 'Code in GT';
		priority: 5;
		question: 'What is the code of this method in the running GT image?';
		object: [ method ];
		view: #gtSourceCodeFor:
]

{ #category : #testing }
GtPharoUpgradeMethodRecord >> hasPatchPragma [
	^ patchArgument notNil
]

{ #category : #testing }
GtPharoUpgradeMethodRecord >> hasSameContentAs: aRecord [
	^ self hasSameSourceAs: aRecord
]

{ #category : #testing }
GtPharoUpgradeMethodRecord >> hasSamePlaceAs: aRecord [
	^ packageName = aRecord packageName
]

{ #category : #testing }
GtPharoUpgradeMethodRecord >> hasSameSourceAs: aRecord [
	^ aRecord notNil and: [ sourceKey = aRecord sourceKey ]
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> isExtension [
	^ isExtension
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> isExtension: aBoolean [
	isExtension := aBoolean
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> isMeta [
	^ isMeta
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> isMeta: aBoolean [
	isMeta := aBoolean
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> key [
	^ self class
		keyForClassName: className
		isMeta: isMeta
		selector: selector
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> packageName [
	^ packageName
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> packageName: aSymbol [
	packageName := aSymbol
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> patchArgument [
	^ patchArgument
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> patchArgument: aSymbolOrNil [
	patchArgument := aSymbolOrNil
]

{ #category : #printing }
GtPharoUpgradeMethodRecord >> printOn: aStream [
	aStream nextPutAll: self key
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> protocol [
	^ protocol
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> protocol: aSymbol [
	protocol := aSymbol
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> selector [
	^ selector
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> selector: aSymbol [
	selector := aSymbol
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> sourceKey [
	^ sourceKey
]

{ #category : #accessing }
GtPharoUpgradeMethodRecord >> sourceKey: aString [
	sourceKey := aString
]

{ #category : #printing }
GtPharoUpgradeMethodRecord >> stateDescription [
	^ packageName , ' ' , sourceKey
]
