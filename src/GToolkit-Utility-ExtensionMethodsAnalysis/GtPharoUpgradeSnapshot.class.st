"
I am the snapshot of one image (run 1): methods by key, classes by name, package names, the alias globals (A lines: an old class name and the class it now names), the version, and the errors of the script (E lines) that the report shows. I am read from the file written by the snapshot script of GtPharoUpgradeScripts.
My ancestor walk follows aliases both ways: a name I keep only as an alias stays in the chain and the walk continues at its target; above one of my classes come first its alias names, so GT code written on an old name (RBRefactoryChange) is found above the class that now has the name's methods (ReChange's subclasses).
"
Class {
	#name : #GtPharoUpgradeSnapshot,
	#superclass : #Object,
	#instVars : [
		'label',
		'version',
		'methods',
		'classes',
		'packages',
		'aliases',
		'aliasNamesIndex',
		'errors',
		'implementorsIndex',
		'traitNamesIndex',
		'ancestorsIndex'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeSnapshot class >> fromFile: aFileReference label: aString [
	^ self new
		label: aString;
		readFromString: aFileReference asFileReference contents;
		yourself
]

{ #category : #adding }
GtPharoUpgradeSnapshot >> addAlias: anAliasName target: aClassName [
	aliases at: anAliasName asSymbol put: aClassName asSymbol.
	aliasNamesIndex := nil.
	ancestorsIndex := nil
]

{ #category : #adding }
GtPharoUpgradeSnapshot >> addClass: aClassRecord [
	classes at: aClassRecord name put: aClassRecord.
	traitNamesIndex := nil.
	ancestorsIndex := nil
]

{ #category : #adding }
GtPharoUpgradeSnapshot >> addMethod: aMethodRecord [
	methods at: aMethodRecord key put: aMethodRecord.
	implementorsIndex := nil
]

{ #category : #adding }
GtPharoUpgradeSnapshot >> addPackage: aPackageName [
	packages add: aPackageName asSymbol
]

{ #category : #querying }
GtPharoUpgradeSnapshot >> aliasNamesOf: aClassName [
	"The names I keep only as aliases of aClassName, e.g. RBRefactoryChange for ReChange in Pharo 14"

	aliasNamesIndex
		ifNil: [ aliasNamesIndex := Dictionary new.
			aliases
				keysAndValuesDo: [ :anAlias :aTarget | 
					(self isAliasOnly: anAlias)
						ifTrue: [ (aliasNamesIndex at: aTarget ifAbsentPut: [ OrderedCollection new ])
								add: anAlias ] ] ].
	^ aliasNamesIndex at: aClassName asSymbol ifAbsent: [ #() ]
]

{ #category : #querying }
GtPharoUpgradeSnapshot >> aliasTargetOf: aName [
	"A global whose value is a class of another name, e.g. RBParser -> OCParser in Pharo 14"

	^ aliases at: aName asSymbol ifAbsent: [ nil ]
]

{ #category : #accessing }
GtPharoUpgradeSnapshot >> aliases [
	^ aliases
]

{ #category : #querying }
GtPharoUpgradeSnapshot >> ancestorsOf: aClassName isMeta: aBoolean fallback: aSnapshotOrNil [
	"Answers class name -> isMeta associations in lookup order above aClassName: the traits (transitively), then each superclass and its traits; a class side continues with Class, ClassDescription, Behavior, Object, ProtoObject and their traits. A class I do not have is looked up in aSnapshotOrNil, so a GT class reaches the base hierarchy through its GT superclasses"

	ancestorsIndex ifNil: [ ancestorsIndex := IdentityDictionary new ].
	^ ((ancestorsIndex
		at: (aSnapshotOrNil ifNil: [ self ])
		ifAbsentPut: [ IdentityDictionary new ])
		at: aBoolean
		ifAbsentPut: [ Dictionary new ])
		at: aClassName
		ifAbsentPut: [ self
				computeAncestorsOf: aClassName
				isMeta: aBoolean
				fallback: aSnapshotOrNil ]
]

{ #category : #accessing }
GtPharoUpgradeSnapshot >> classAt: aClassName [
	^ classes at: aClassName asSymbol ifAbsent: [ nil ]
]

{ #category : #accessing }
GtPharoUpgradeSnapshot >> classes [
	^ classes
]

{ #category : #querying }
GtPharoUpgradeSnapshot >> computeAncestorsOf: aClassName isMeta: aBoolean fallback: aSnapshotOrNil [
	"A class name I only keep as an alias stays in the chain, for the GT code on that name, and the walk continues at its target. Above a class of mine come first its alias names: GT's code on an old name lands on that class"

	| result name visited |
	result := OrderedCollection new.
	visited := Set new.
	name := aClassName.
	[ name notNil and: [ (visited includes: name) not ] ]
		whileTrue: [ | holder |
			visited add: name.
			(self isAliasOnly: name)
				ifTrue: [ name = aClassName ifFalse: [ result add: name -> aBoolean ].
					name := self aliasTargetOf: name ]
				ifFalse: [ holder := self holderOf: name fallback: aSnapshotOrNil.
					holder
						ifNil: [ name := nil ]
						ifNotNil: [ name = aClassName
								ifFalse: [ holder == self
										ifTrue: [ (self aliasNamesOf: name)
												do: [ :each | (visited includes: each) ifFalse: [ result add: each -> aBoolean ] ] ].
									result add: name -> aBoolean ].
							(holder traitNamesOf: name) do: [ :each | result add: each -> aBoolean ].
							name := (holder classAt: name) superclassName ] ] ].
	aBoolean ifTrue: [ result addAll: (self metaclassChainIn: aSnapshotOrNil) ].
	^ result asArray
]

{ #category : #querying }
GtPharoUpgradeSnapshot >> directTraitNamesOf: aClassName [
	| record |
	record := self classAt: aClassName.
	record ifNil: [ ^ #() ].
	^ ((record traitComposition substrings: ' {}/+-#()@.')
		select: [ :each | each first isUppercase and: [ each ~= 'Trait' ] ]) asSet
		asArray
]

{ #category : #accessing }
GtPharoUpgradeSnapshot >> errors [
	^ errors
]

{ #category : #reading }
GtPharoUpgradeSnapshot >> fieldsOf: aLine [
	| fields start index |
	fields := OrderedCollection new: 12.
	start := 1.
	[ (index := aLine indexOf: Character tab startingAt: start) > 0 ]
		whileTrue: [ fields add: (aLine copyFrom: start to: index - 1).
			start := index + 1 ].
	fields add: (aLine copyFrom: start to: aLine size).
	^ fields
]

{ #category : #views }
GtPharoUpgradeSnapshot >> gtClassesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Classes';
		priority: 6;
		question: 'Which classes and traits does this image define?';
		items: [ classes values sorted: [ :a :b | a name <= b name ] ];
		column: 'Name' text: [ :each | each name ];
		column: 'Superclass' text: [ :each | each superclassName ifNil: [ '' ] ];
		column: 'Slots' text: [ :each | each instanceSlots ];
		column: 'Package' text: [ :each | each packageName ]
]

{ #category : #views }
GtPharoUpgradeSnapshot >> gtErrorsFor: aView [
	<gtView>
	errors ifEmpty: [ ^ aView empty ].
	^ aView list
		title: 'Errors';
		priority: 7;
		question: 'Which classes could the snapshot script not read, and why?';
		items: [ errors ]
]

{ #category : #views }
GtPharoUpgradeSnapshot >> gtMethodsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Methods';
		priority: 5;
		question: 'Which local methods does this image have?';
		items: [ methods values sorted: [ :a :b | a key <= b key ] ];
		column: 'Key' text: [ :each | each key ];
		column: 'Package' text: [ :each | each packageName ];
		column: 'Source key' text: [ :each | each sourceKey ];
		column: 'gtPharoPatch:' text: [ :each | each patchArgument ifNil: [ '' ] ]
]

{ #category : #views }
GtPharoUpgradeSnapshot >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summary';
		priority: 1;
		question: 'What does this snapshot hold?';
		items: [ {'Label' -> label.
				'Version' -> (version ifNil: [ '' ]).
				'Methods' -> methods size.
				'Classes and traits' -> classes size.
				'Packages' -> packages size.
				'Deprecated packages'
					-> (packages count: [ :each | self isDeprecatedPackage: each ]).
				'Alias globals (old class names kept)' -> aliases size.
				'Methods with gtPharoPatch:'
					-> (methods count: [ :each | each hasPatchPragma ]).
				'Classes the script could not read' -> errors size} ];
		column: 'Item' text: [ :each | each key ];
		column: 'Value' text: [ :each | each value ]
]

{ #category : #querying }
GtPharoUpgradeSnapshot >> holderOf: aClassName fallback: aSnapshotOrNil [
	(self classAt: aClassName) ifNotNil: [ ^ self ].
	^ aSnapshotOrNil
		ifNotNil: [ (aSnapshotOrNil classAt: aClassName) ifNotNil: [ aSnapshotOrNil ] ]
]

{ #category : #querying }
GtPharoUpgradeSnapshot >> implementorsOf: aSelector [
	implementorsIndex
		ifNil: [ implementorsIndex := Dictionary new.
			methods
				do: [ :each | 
					(implementorsIndex at: each selector ifAbsentPut: [ OrderedCollection new ])
						add: each ] ].
	^ implementorsIndex at: aSelector asSymbol ifAbsent: [ #() ]
]

{ #category : #testing }
GtPharoUpgradeSnapshot >> includesPackage: aPackageName [
	^ packages includes: aPackageName asSymbol
]

{ #category : #querying }
GtPharoUpgradeSnapshot >> inheritedMethodFor: aMethodRecord [
	(self classAt: aMethodRecord className) ifNil: [ ^ nil ].
	^ self inheritedMethodFor: aMethodRecord in: self
]

{ #category : #querying }
GtPharoUpgradeSnapshot >> inheritedMethodFor: aMethodRecord in: aSnapshot [
	(self
		ancestorsOf: aMethodRecord className
		isMeta: aMethodRecord isMeta
		fallback: nil)
		do: [ :each | 
			(aSnapshot
				methodAt: (GtPharoUpgradeMethodRecord
						keyForClassName: each key
						isMeta: each value
						selector: aMethodRecord selector)) ifNotNil: [ :found | ^ found ] ].
	^ nil
]

{ #category : #initialization }
GtPharoUpgradeSnapshot >> initialize [
	super initialize.
	label := 'snapshot'.
	methods := Dictionary new.
	classes := Dictionary new.
	packages := Set new.
	aliases := Dictionary new.
	errors := OrderedCollection new
]

{ #category : #querying }
GtPharoUpgradeSnapshot >> isAliasOnly: aClassName [
	^ (self classAt: aClassName) isNil
		and: [ (self aliasTargetOf: aClassName) notNil ]
]

{ #category : #testing }
GtPharoUpgradeSnapshot >> isDeprecatedPackage: aPackageName [
	^ aPackageName notNil and: [ aPackageName beginsWith: 'Deprecated' ]
]

{ #category : #accessing }
GtPharoUpgradeSnapshot >> label [
	^ label
]

{ #category : #accessing }
GtPharoUpgradeSnapshot >> label: aString [
	label := aString
]

{ #category : #accessing }
GtPharoUpgradeSnapshot >> majorVersion [
	"From a version such as Pharo-13.1.0+SNAPSHOT.build.750..."

	| digits |
	version ifNil: [ ^ nil ].
	digits := (version copyAfter: $-) copyUpTo: $..
	^ (digits notEmpty and: [ digits allSatisfy: #isDigit ])
		ifTrue: [ digits asNumber ]
]

{ #category : #querying }
GtPharoUpgradeSnapshot >> metaclassChainIn: aSnapshotOrNil [
	"Above the class side of a root class come Class and its ancestors, with their traits"

	(self holderOf: #Class fallback: aSnapshotOrNil)
		ifNil: [ ^ #(#Class #ClassDescription #Behavior #Object #ProtoObject)
				collect: [ :each | each -> false ] ].
	^ {#Class -> false}
		, (self
				ancestorsOf: #Class
				isMeta: false
				fallback: aSnapshotOrNil) asArray
]

{ #category : #accessing }
GtPharoUpgradeSnapshot >> methodAt: aKey [
	^ methods at: aKey ifAbsent: [ nil ]
]

{ #category : #accessing }
GtPharoUpgradeSnapshot >> methods [
	^ methods
]

{ #category : #accessing }
GtPharoUpgradeSnapshot >> packages [
	^ packages
]

{ #category : #printing }
GtPharoUpgradeSnapshot >> printOn: aStream [
	aStream
		nextPutAll: label;
		nextPutAll: ' (';
		print: methods size;
		nextPutAll: ' methods, ';
		print: classes size;
		nextPutAll: ' classes, ';
		print: packages size;
		nextPutAll: ' packages)'
]

{ #category : #reading }
GtPharoUpgradeSnapshot >> readFromString: aString [
	aString
		linesDo: [ :aLine | 
			aLine
				ifNotEmpty: [ | fields type |
					fields := self fieldsOf: aLine.
					type := fields removeFirst.
					type = 'M'
						ifTrue: [ self addMethod: (GtPharoUpgradeMethodRecord fromFields: fields) ].
					type = 'C'
						ifTrue: [ self addClass: (GtPharoUpgradeClassRecord fromFields: fields) ].
					type = 'P' ifTrue: [ self addPackage: fields first ].
					type = 'A' ifTrue: [ self addAlias: fields first target: fields second ].
					type = 'E' ifTrue: [ errors add: (' ' join: fields) ].
					type = 'V' ifTrue: [ version := fields first ] ] ]
]

{ #category : #querying }
GtPharoUpgradeSnapshot >> traitNamesOf: aClassName [
	traitNamesIndex ifNil: [ traitNamesIndex := Dictionary new ].
	^ traitNamesIndex
		at: aClassName asSymbol
		ifAbsentPut: [ | result toVisit |
			result := OrderedCollection new.
			toVisit := OrderedCollection withAll: (self directTraitNamesOf: aClassName).
			[ toVisit isEmpty ]
				whileFalse: [ | each |
					each := toVisit removeFirst.
					(result includes: each)
						ifFalse: [ result add: each.
							toVisit addAll: (self directTraitNamesOf: each) ] ].
			result asArray ]
]

{ #category : #accessing }
GtPharoUpgradeSnapshot >> version [
	^ version
]

{ #category : #accessing }
GtPharoUpgradeSnapshot >> version: aString [
	version := aString
]
