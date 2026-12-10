"
I build a small in-memory image for the examples: classes, traits and methods given by key and source. Packages are added as they are used. In-memory records use the source itself as source key: keys are only compared for equality.
"
Class {
	#name : #GtPharoUpgradeImageFixture,
	#superclass : #Object,
	#instVars : [
		'snapshot',
		'sources',
		'compileResults'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-Examples'
}

{ #category : #'instance creation' }
GtPharoUpgradeImageFixture class >> labeled: aString [
	^ self new setLabel: aString
]

{ #category : #adding }
GtPharoUpgradeImageFixture >> alias: anAliasName to: aClassName [
	snapshot addAlias: anAliasName target: aClassName
]

{ #category : #building }
GtPharoUpgradeImageFixture >> class: aName superclass: aSuperclassName package: aPackageName [
	self
		class: aName
		superclass: aSuperclassName
		slots: ''
		package: aPackageName
		traits: '{}'
]

{ #category : #building }
GtPharoUpgradeImageFixture >> class: aName superclass: aSuperclassName slots: aString package: aPackageName traits: aTraitComposition [
	snapshot addPackage: aPackageName.
	snapshot
		addClass: (GtPharoUpgradeClassRecord new
				name: aName asSymbol;
				isTrait: false;
				superclassName: (aSuperclassName ifNotNil: [ aSuperclassName asSymbol ]);
				instanceSlots: aString;
				classSlots: '';
				classVariables: '';
				sharedPools: '';
				traitComposition: aTraitComposition , ' / {}';
				packageName: aPackageName asSymbol;
				tagName: aPackageName asSymbol;
				yourself)
]

{ #category : #private }
GtPharoUpgradeImageFixture >> classNameOf: aKey [
	^ GtPharoUpgradeMethodRecord classNameOfKey: aKey
]

{ #category : #adding }
GtPharoUpgradeImageFixture >> compileResults: anArray [
	"In the format of the compile check script: class name, meta flag, selector, status, undeclared, unknown, self and super sends not understood"

	compileResults := anArray
]

{ #category : #accessing }
GtPharoUpgradeImageFixture >> image [
	^ (GtPharoUpgradeInMemoryImage snapshot: snapshot sources: sources)
		compileResults: compileResults;
		yourself
]

{ #category : #building }
GtPharoUpgradeImageFixture >> method: aKey source: aSource [
	self
		method: aKey
		source: aSource
		package: (snapshot classAt: (self classNameOf: aKey)) packageName
]

{ #category : #building }
GtPharoUpgradeImageFixture >> method: aKey source: aSource package: aPackageName [
	self
		method: aKey
		source: aSource
		package: aPackageName
		patch: nil
]

{ #category : #building }
GtPharoUpgradeImageFixture >> method: aKey source: aSource package: aPackageName patch: aPatchArgumentOrNil [
	snapshot addPackage: aPackageName.
	snapshot
		addMethod: (GtPharoUpgradeMethodRecord new
				className: (self classNameOf: aKey) asSymbol;
				isMeta: ((aKey copyUpToSubstring: '>>#') endsWith: ' class');
				selector: (aKey copyAfterLast: $#) asSymbol;
				packageName: aPackageName asSymbol;
				protocol: #fixture;
				isExtension: false;
				sourceKey: aSource;
				patchArgument: aPatchArgumentOrNil;
				yourself).
	sources at: aKey put: aSource
]

{ #category : #building }
GtPharoUpgradeImageFixture >> remove: aMethodKeyOrClassName [
	(GtPharoUpgradeMethodRecord isMethodKey: aMethodKeyOrClassName)
		ifTrue: [ snapshot methods removeKey: aMethodKeyOrClassName ifAbsent: [  ].
			sources removeKey: aMethodKeyOrClassName ifAbsent: [  ] ]
		ifFalse: [ snapshot classes
				removeKey: aMethodKeyOrClassName asSymbol
				ifAbsent: [  ] ]
]

{ #category : #building }
GtPharoUpgradeImageFixture >> removePackage: aPackageName [
	snapshot packages remove: aPackageName asSymbol ifAbsent: [  ].
	(snapshot classes select: [ :each | each packageName = aPackageName asSymbol ])
		do: [ :each | self remove: each name ]
]

{ #category : #initialization }
GtPharoUpgradeImageFixture >> setLabel: aString [
	snapshot := GtPharoUpgradeSnapshot new label: aString.
	sources := Dictionary new
]

{ #category : #accessing }
GtPharoUpgradeImageFixture >> snapshot [
	^ snapshot
]

{ #category : #building }
GtPharoUpgradeImageFixture >> trait: aName package: aPackageName [
	self
		class: aName
		superclass: nil
		slots: ''
		package: aPackageName
		traits: '{}'.
	(snapshot classAt: aName) isTrait: true
]

{ #category : #building }
GtPharoUpgradeImageFixture >> version: aString [
	snapshot version: aString
]
