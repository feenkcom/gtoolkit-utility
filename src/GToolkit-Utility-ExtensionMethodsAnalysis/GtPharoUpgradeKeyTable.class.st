"
I am the engine's key table: one row per method or class key, from the union of the GT footprint (with all methods and classes of the packages GT replaces), the keys of the Pharo diff and the dependence surface (the base classes GT extends, the base ancestors of GT classes, the base methods GT code overrides, the classes GT code references). Each row holds the key's state in the old base, the GT image and the new base; a state in the new base also says what an absent method inherits there and which class an absent class name (and so its methods) is an alias of.
I hold the three images, so I answer the source of any key in any role (textOf:in:, fetched on first use) and the diffs the views show (sourceDiffFrom:key:to:key:). The Pharo changes, footprint entries and rows I am built from point back to me.
I also answer the lookups the rules need: GT-changed code (absent from the old base or different from it), method lookup with GT's code loaded over a base, through superclasses, traits and the metaclass chain up to Class, ClassDescription and Behavior (GT classes reach the base hierarchy through their GT superclasses; a renamed class continues at its alias target, and GT code on an old name is found above the class that took the name), the code query over the GT-changed code, and the compile check (run 3).
"
Class {
	#name : #GtPharoUpgradeKeyTable,
	#superclass : #Object,
	#instVars : [
		'images',
		'snapshots',
		'origin',
		'diff',
		'footprint',
		'codeQuery',
		'compileCheck',
		'methodRows',
		'classRows',
		'surfaceKeys',
		'gtChangedMethods',
		'gtChangedImplementors',
		'gtChangedByClass',
		'gtDescendants'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeKeyTable class >> images: aDictionary origin: anOrigin diff: aDiff footprint: aFootprint [
	^ self new
		setImages: aDictionary
			origin: anOrigin
			diff: aDiff
			footprint: aFootprint;
		computeGtChangedCode;
		computeRows;
		yourself
]

{ #category : #computing }
GtPharoUpgradeKeyTable >> addDependenceSurfaceRows [
	"What GT relies on: the base classes GT extends, the base ancestors of GT classes, the base methods GT code overrides and the base classes GT code references"

	gtChangedByClass
		keysDo: [ :aClassName | self addSurfaceRowAt: aClassName subject: #class ].
	self gtDescendants
		keysDo: [ :aClassName | self addSurfaceRowAt: aClassName subject: #class ].
	gtChangedMethods
		do: [ :each | 
			(self overriddenBaseMethodOf: each)
				ifNotNil: [ :aBaseRecord | self addSurfaceRowAt: aBaseRecord key subject: #method ] ].
	codeQuery referencedNames
		do: [ :aName | self addSurfaceRowAt: aName subject: #class ]
]

{ #category : #computing }
GtPharoUpgradeKeyTable >> addReplacedPackageRows [
	snapshots
		do: [ :aSnapshot | 
			aSnapshot methods
				do: [ :each | 
					(origin isReplacedPackage: each packageName)
						ifTrue: [ self rowAt: each key subject: #method ] ].
			aSnapshot classes
				do: [ :each | 
					(origin isReplacedPackage: each packageName)
						ifTrue: [ self rowAt: each name subject: #class ] ] ]
]

{ #category : #computing }
GtPharoUpgradeKeyTable >> addSurfaceRowAt: aKey subject: aSubject [
	(aSubject = #class and: [ ((self snapshotAt: #old) classAt: aKey) isNil ])
		ifTrue: [ ^ self ].
	surfaceKeys add: aKey.
	self rowAt: aKey subject: aSubject
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> ancestorsOf: aClassName isMeta: aBoolean after: aRole [
	^ (self snapshotAt: aRole)
		ancestorsOf: aClassName
		isMeta: aBoolean
		fallback: self gtSnapshot
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> anyMethodRecordAt: aKey [
	snapshots do: [ :each | (each methodAt: aKey) ifNotNil: [ :found | ^ found ] ].
	^ nil
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> baseAncestorsOf: aGtClassName [
	| result name |
	result := OrderedCollection new.
	name := (self gtSnapshot classAt: aGtClassName) superclassName.
	[ name notNil
		and: [ (self gtSnapshot classAt: name) notNil and: [ (result includes: name) not ] ] ]
		whileTrue: [ ((self snapshotAt: #old) classAt: name) ifNotNil: [ result add: name ].
			name := (self gtSnapshot classAt: name) superclassName ].
	^ result
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> changedRows [
	^ self rows select: [ :each | each change notNil ]
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> classRowAt: aClassName [
	^ classRows at: aClassName asSymbol ifAbsent: [ nil ]
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> codeQuery [
	^ codeQuery
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> codeQuery: aCodeQuery [
	codeQuery := aCodeQuery
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> compileCheck [
	^ compileCheck
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> compileCheck: aCompileCheck [
	compileCheck := aCompileCheck
]

{ #category : #sources }
GtPharoUpgradeKeyTable >> compiledMethodInGtAt: aKey [
	"Only when the GT image is the running image"

	(GtPharoUpgradeMethodRecord isMethodKey: aKey) ifFalse: [ ^ nil ].
	^ (self recordAt: aKey in: #gt)
		ifNotNil: [ :aRecord | (self imageAt: #gt) compiledMethodOf: aRecord ]
]

{ #category : #computing }
GtPharoUpgradeKeyTable >> computeGtChangedCode [
	"GT-changed: absent from the old base or different from it, whatever package holds the method"

	gtChangedMethods := Dictionary new.
	gtChangedImplementors := Dictionary new.
	gtChangedByClass := Dictionary new.
	self gtSnapshot methods
		do: [ :each | 
			(each hasSameSourceAs: ((self snapshotAt: #old) methodAt: each key))
				ifFalse: [ gtChangedMethods at: each key put: each.
					(gtChangedImplementors
						at: each selector
						ifAbsentPut: [ OrderedCollection new ]) add: each.
					(gtChangedByClass at: each className ifAbsentPut: [ OrderedCollection new ])
						add: each ] ]
]

{ #category : #computing }
GtPharoUpgradeKeyTable >> computeRows [
	methodRows := Dictionary new.
	classRows := Dictionary new.
	surfaceKeys := Set new.
	footprint entries
		do: [ :each | 
			each keyTable: self.
			each subject = #package
				ifFalse: [ self rowAt: each key subject: each subject ] ].
	diff changes
		do: [ :each | 
			each keyTable: self.
			each subject = #package
				ifFalse: [ self rowAt: each key subject: each subject ] ].
	self addReplacedPackageRows
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> definerOf: aSelector from: aClassName isMeta: aBoolean after: aRole [
	"Lookup that starts at aClassName itself, with the GT-changed code loaded over the base of aRole"

	^ (self
		methodAt: (GtPharoUpgradeMethodRecord
				keyForClassName: aClassName
				isMeta: aBoolean
				selector: aSelector)
		after: aRole)
		ifNil: [ self
				firstDefinerOf: aSelector
				above: aClassName
				isMeta: aBoolean
				after: aRole ]
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> diff [
	^ diff
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> exists: aClassName after: aRole [
	"A base class of aRole, a GT class, or a name the base of aRole keeps as an alias: GT's extensions of a renamed class go to its target"

	| snapshot |
	snapshot := self snapshotAt: aRole.
	^ (snapshot classAt: aClassName) notNil
		or: [ ((self snapshotAt: #old) classAt: aClassName) isNil
				or: [ (snapshot aliasTargetOf: aClassName) notNil ] ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> firstDefinerOf: aSelector above: aClassName isMeta: aBoolean after: aRole [
	(self
		ancestorsOf: aClassName
		isMeta: aBoolean
		after: aRole)
		do: [ :each | 
			(self
				methodAt: (GtPharoUpgradeMethodRecord
						keyForClassName: each key
						isMeta: each value
						selector: aSelector)
				after: aRole) ifNotNil: [ :found | ^ found ] ].
	^ nil
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> follows: aMethodRecord renameTo: aClassName [
	"Whether aMethodRecord reaches the method of aClassName through a rename: it is GT code on the old name of aClassName, or before the upgrade it overrode a method of a class the new base keeps only as an alias"

	| new oldDefiner |
	new := self snapshotAt: #new.
	((new isAliasOnly: aMethodRecord className)
		and: [ (new aliasTargetOf: aMethodRecord className) = aClassName asSymbol ])
		ifTrue: [ ^ true ].
	oldDefiner := self
			firstDefinerOf: aMethodRecord selector
			above: aMethodRecord className
			isMeta: aMethodRecord isMeta
			after: #old.
	^ oldDefiner notNil and: [ new isAliasOnly: oldDefiner className ]
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> footprint [
	^ footprint
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> gtChangedImplementorsOf: aSelector [
	^ gtChangedImplementors at: aSelector asSymbol ifAbsent: [ #() ]
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> gtChangedMethods [
	^ gtChangedMethods
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> gtChangedMethodsOfClass: aClassName [
	^ gtChangedByClass at: aClassName asSymbol ifAbsent: [ #() ]
]

{ #category : #views }
GtPharoUpgradeKeyTable >> gtChangedRowsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Changed rows';
		priority: 1;
		question: 'Which keys did Pharo change, and what does GT have there?';
		items: [ self changedRows sorted: [ :a :b | a key asString <= b key asString ] ];
		column: 'Key' text: [ :each | each key asString ];
		column: 'Change'
			text: [ :each | each change kind , ' (' , each change grade , ')' ]
			width: 160;
		column: 'GT' text: [ :each | (each stateAt: #gt) description ];
		column: 'Footprint'
			text: [ :each | ', ' join: (each entries collect: [ :e | e kind ]) ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> gtClasses [
	"Classes in GT packages that the old base does not have"

	^ self gtSnapshot classes
		select: [ :each | 
			((self snapshotAt: #old) classAt: each name) isNil
				and: [ origin isGtPackage: each packageName ] ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> gtClassesDefinedOver: aClassName [
	"GT classes whose superclass chain reaches aClassName through GT classes or through classes the new base no longer has. A base class the new base keeps in between takes the new definition: the GT class below it does not name aClassName"

	^ (self gtDescendantsOf: aClassName)
		select: [ :each | self isOpenChainFrom: each name to: aClassName ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> gtDescendants [
	"Base class name -> the GT classes that have it as an ancestor, along the whole superclass chain"

	^ gtDescendants
		ifNil: [ gtDescendants := Dictionary new.
			self gtClasses
				do: [ :aGtClass | 
					(self baseAncestorsOf: aGtClass name)
						do: [ :each | (gtDescendants at: each ifAbsentPut: [ OrderedCollection new ]) add: aGtClass ] ].
			gtDescendants ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> gtDescendantsOf: aClassName [
	^ self gtDescendants at: aClassName asSymbol ifAbsent: [ #() ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> gtMethodsUsing: aSlotName in: aClassName [
	"GT-changed instance-side methods of the class and of the GT classes below it that use the slot"

	| candidates |
	candidates := (self gtChangedMethodsOfClass: aClassName) asOrderedCollection.
	(self gtDescendantsOf: aClassName)
		do: [ :each | candidates addAll: (self gtChangedMethodsOfClass: each name) ].
	^ codeQuery
		keysAmong: (candidates reject: [ :each | each isMeta ] thenCollect: [ :each | each key ])
		usingVariable: aSlotName
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> gtOverridersOf: aRow after: aRole [
	"GT-changed methods whose next implementation up the hierarchy is the method of aRow. Most implementors of a selector such as #initialize are not below the class of aRow: that test comes first"

	| className isMeta selector |
	className := aRow className.
	isMeta := aRow isMeta.
	selector := aRow selector.
	^ (gtChangedImplementors at: selector ifAbsent: [ #() ])
		select: [ :each | 
			(self
				isClass: className
				isMeta: isMeta
				above: each
				after: aRole)
				and: [ self
						isNextImplementation: aRow key
						of: selector
						above: each
						after: aRole ] ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> gtReferencesTo: aClassName [
	^ codeQuery referencesTo: aClassName
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> gtSendersBrokenByRemovalOf: aRow to: aReceiverName [
	"GT methods whose self or super send of the selector of aRow reached the method of aRow before the upgrade and finds nothing after it. The cheap tests come first: a selector such as #name has thousands of senders"

	| className isMeta |
	className := aRow className.
	isMeta := aRow isMeta.
	^ (self gtSendersOf: aRow selector)
		select: [ :aKey | 
			aKey ~= aRow key
				and: [ (gtChangedMethods at: aKey ifAbsent: [ nil ])
						ifNil: [ false ]
						ifNotNil: [ :aSender | 
							((aSender className = className and: [ aSender isMeta = isMeta ])
								or: [ self
										isClass: className
										isMeta: isMeta
										above: aSender
										after: #old ])
								and: [ (codeQuery
										does: aKey
										send: aRow selector
										to: aReceiverName)
										and: [ self
												isSend: aRow selector
												by: aSender
												to: aReceiverName
												brokenByRemovalOf: aRow key ] ] ] ] ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> gtSendersOf: aSelector [
	^ codeQuery sendersOf: aSelector
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> gtSnapshot [
	^ self snapshotAt: #gt
]

{ #category : #views }
GtPharoUpgradeKeyTable >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summary';
		priority: 2;
		question: 'What does the key table hold?';
		items: [ {'Method rows' -> methodRows size.
				'Class rows' -> classRows size.
				'Rows with a Pharo change' -> self changedRows size.
				'Rows with a GT footprint entry'
					-> (self rows count: [ :each | each entries notEmpty ]).
				'GT-changed methods (absent from the old base or different)'
					-> gtChangedMethods size.
				'Images' -> (', ' join: self roles)} ];
		column: 'Item' text: [ :each | each key ];
		column: 'Value'
			text: [ :each | each value ]
			width: 120
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> gtSuperSendersOf: aRow after: aRole [
	| className isMeta selector |
	className := aRow className.
	isMeta := aRow isMeta.
	selector := aRow selector.
	^ ((codeQuery superSendersOf: selector)
		collect: [ :each | gtChangedMethods at: each ifAbsent: [ nil ] ]
		thenSelect: [ :each | 
			each notNil
				and: [ (self
						isClass: className
						isMeta: isMeta
						above: each
						after: aRole)
						and: [ self
								isNextImplementation: aRow key
								of: selector
								above: each
								after: aRole ] ] ]) asArray
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> imageAt: aRole [
	^ images at: aRole
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> images [
	^ images
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> inheritedSlotNamesOf: aClassName after: aRole [
	| snapshot |
	snapshot := self snapshotAt: aRole.
	^ (snapshot
		ancestorsOf: aClassName
		isMeta: false
		fallback: nil)
		flatCollect: [ :each | 
			(snapshot classAt: each key)
				ifNil: [ #() ]
				ifNotNil: [ :aRecord | aRecord instanceSlotNames ] ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> isClass: aClassName isMeta: aBoolean above: aMethodRecord after: aRole [
	"Whether aClassName is an ancestor of the class of aMethodRecord in aRole, the only place a lookup from aMethodRecord can reach a method of aClassName"

	^ (self
		ancestorsOf: aMethodRecord className
		isMeta: aMethodRecord isMeta
		after: aRole)
		anySatisfy: [ :each | each value = aBoolean and: [ each key = aClassName ] ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> isFirstRemovedImplementor: aRow [
	"Whether aRow is, by key, the first of the old implementors of its selector that Pharo really removed outside the replaced packages"

	^ (((self snapshotAt: #old) implementorsOf: aRow selector)
		collect: [ :each | each key ]
		thenSelect: [ :aKey | 
			(self methodRowAt: aKey)
				ifNil: [ false ]
				ifNotNil: [ :each | 
					(each hasRealChangeOfKind: #removed)
						and: [ (self isInReplacedPackage: each) not ] ] ]) asSortedCollection
		ifEmpty: [ true ]
		ifNotEmpty: [ :someKeys | someKeys first = aRow key ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> isGoneEverywhere: aSelector [
	"No implementor in the new base, and none that GT provides"

	^ ((self snapshotAt: #new) implementorsOf: aSelector) isEmpty
		and: [ (self isGtProvidedSelector: aSelector after: #new) not ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> isGtChanged: aKey [
	^ gtChangedMethods includesKey: aKey
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> isGtProvidedClass: aName [
	"GT-provided: in the GT image and not in the old base"

	^ (self gtSnapshot classAt: aName) notNil
		and: [ ((self snapshotAt: #old) classAt: aName) isNil ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> isGtProvidedSelector: aSelector after: aRole [
	"GT-provided: implemented by GT code that the old base does not have, on a class that exists over the base of aRole"

	^ (gtChangedImplementors at: aSelector asSymbol ifAbsent: [ #() ])
		anySatisfy: [ :each | 
			((self snapshotAt: #old) methodAt: each key) isNil
				and: [ self exists: each className after: aRole ] ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> isInReplacedPackage: aRow [
	^ aRow basePackageNames anySatisfy: [ :each | origin isReplacedPackage: each ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> isMovedUp: aKey [
	"Pharo removed the method and the class inherits one in the new base: a move, or a deleted override"

	^ (self methodRowAt: aKey)
		ifNil: [ false ]
		ifNotNil: [ :aRow | 
			(aRow hasRealChangeOfKind: #removed)
				and: [ (aRow stateAt: #new) inheritedFrom notNil ] ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> isNextImplementation: aKey of: aSelector above: aMethodRecord after: aRole [
	"Whether an override of aSelector by aMethodRecord, or a super send of aSelector from it, reaches the method aKey first"

	^ (self
		firstDefinerOf: aSelector
		above: aMethodRecord className
		isMeta: aMethodRecord isMeta
		after: aRole) ifNil: [ false ] ifNotNil: [ :found | found key = aKey ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> isOnlyDeprecated: aSelector [
	| implementors new |
	new := self snapshotAt: #new.
	implementors := new implementorsOf: aSelector.
	^ implementors notEmpty
		and: [ (implementors
				allSatisfy: [ :each | new isDeprecatedPackage: each packageName ])
				and: [ (self isGtProvidedSelector: aSelector after: #new) not ] ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> isOpenChainFrom: aGtClassName to: aClassName [
	| name |
	name := (self gtSnapshot classAt: aGtClassName) superclassName.
	[ name notNil and: [ name asSymbol ~= aClassName asSymbol ] ]
		whileTrue: [ (((self snapshotAt: #old) classAt: name) notNil
				and: [ ((self snapshotAt: #new) classAt: name) notNil ]) ifTrue: [ ^ false ].
			name := (self gtSnapshot classAt: name) superclassName ].
	^ name notNil
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> isRemovedClass: aClassName [
	^ ((self snapshotAt: #new) classAt: aClassName) isNil
		and: [ ((self snapshotAt: #old) classAt: aClassName) notNil ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> isRenamedCopy: aRow [
	"Whether the method Pharo added is one its class had under an old name the new base keeps as an alias, e.g. ReCompositeChange>>#postCopy, which RBCompositeRefactoryChange had: what it hides, it hid before"

	^ ((self snapshotAt: #new) aliasNamesOf: aRow className)
		anySatisfy: [ :each | 
			(self
				methodAt: (GtPharoUpgradeMethodRecord
						keyForClassName: each
						isMeta: aRow isMeta
						selector: aRow selector)
				after: #old) notNil ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> isSend: aSelector by: aMethodRecord to: aReceiverName brokenByRemovalOf: aKey [
	^ (self
		send: aSelector
		by: aMethodRecord
		to: aReceiverName
		reached: aKey)
		and: [ (self
				lookupOf: aSelector
				sentBy: aMethodRecord
				to: aReceiverName
				after: #new) isNil ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> isTestCaseClass: aClassName [
	^ (self
		ancestorsOf: aClassName
		isMeta: false
		after: #gt) anySatisfy: [ :each | each key = #TestCase ]
]

{ #category : #sources }
GtPharoUpgradeKeyTable >> labelOf: aRole [
	^ {#old -> 'Old Pharo'.
		#new -> 'New Pharo'.
		#gt -> 'GT'} asDictionary at: aRole
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> lookupOf: aSelector sentBy: aMethodRecord to: aReceiverName after: aRole [
	^ aReceiverName = #super
		ifTrue: [ self
				firstDefinerOf: aSelector
				above: aMethodRecord className
				isMeta: aMethodRecord isMeta
				after: aRole ]
		ifFalse: [ self
				definerOf: aSelector
				from: aMethodRecord className
				isMeta: aMethodRecord isMeta
				after: aRole ]
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> methodAt: aKey after: aRole [
	"After the upgrade, the GT-changed code is loaded over the base of aRole"

	^ gtChangedMethods
		at: aKey
		ifAbsent: [ (self snapshotAt: aRole) methodAt: aKey ]
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> methodRowAt: aKey [
	^ methodRows at: aKey ifAbsent: [ nil ]
]

{ #category : #computing }
GtPharoUpgradeKeyTable >> newRowAt: aKey subject: aSubject [
	| row |
	row := GtPharoUpgradeKeyRow key: aKey subject: aSubject.
	row table: self.
	snapshots
		keysDo: [ :aRole | 
			row
				addState: (self
						stateOf: aKey
						subject: aSubject
						in: aRole) ].
	row change: (diff changeAt: aKey subject: aSubject).
	row
		entries: ((footprint entriesAt: aKey) select: [ :each | each subject = aSubject ]).
	^ row
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> origin [
	^ origin
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> overriddenBaseMethodOf: aGtRecord [
	| old |
	old := self snapshotAt: #old.
	(old implementorsOf: aGtRecord selector) ifEmpty: [ ^ nil ].
	(old
		ancestorsOf: aGtRecord className
		isMeta: aGtRecord isMeta
		fallback: self gtSnapshot)
		do: [ :each | 
			(old
				methodAt: (GtPharoUpgradeMethodRecord
						keyForClassName: each key
						isMeta: each value
						selector: aGtRecord selector)) ifNotNil: [ :found | ^ found ] ].
	^ nil
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> overridesSomething: aMethodRecord after: aRole [
	"Whether a lookup above the class of aMethodRecord still finds an implementation of its selector, with GT's code loaded over the base of aRole"

	^ (self
		firstDefinerOf: aMethodRecord selector
		above: aMethodRecord className
		isMeta: aMethodRecord isMeta
		after: aRole) notNil
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> overrodeMovedMethod: aMethodRecord [
	"Whether, before the upgrade, the next implementation above aMethodRecord was a method Pharo removed while the class still inherits one: Inherited now covers it"

	^ (self
		firstDefinerOf: aMethodRecord selector
		above: aMethodRecord className
		isMeta: aMethodRecord isMeta
		after: #old) ifNil: [ false ] ifNotNil: [ :found | self isMovedUp: found key ]
]

{ #category : #printing }
GtPharoUpgradeKeyTable >> printOn: aStream [
	aStream
		nextPutAll: 'Key table (';
		print: methodRows size;
		nextPutAll: ' method rows, ';
		print: classRows size;
		nextPutAll: ' class rows)'
]

{ #category : #sources }
GtPharoUpgradeKeyTable >> recordAt: aKey in: aRole [
	| snapshot |
	snapshot := self snapshotAt: aRole.
	^ (GtPharoUpgradeMethodRecord isMethodKey: aKey)
		ifTrue: [ snapshot methodAt: aKey ]
		ifFalse: [ snapshot classAt: aKey ]
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> roles [
	^ snapshots keys
]

{ #category : #computing }
GtPharoUpgradeKeyTable >> rowAt: aKey subject: aSubject [
	^ (aSubject = #method ifTrue: [ methodRows ] ifFalse: [ classRows ])
		at: aKey
		ifAbsentPut: [ self newRowAt: aKey subject: aSubject ]
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> rows [
	^ methodRows values , classRows values
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> rowsToTest [
	"Rows with a Pharo change, and rows whose GT code has a problem in the compile check"

	compileCheck ifNil: [ ^ self changedRows ].
	^ self changedRows
		, (compileCheck problemKeys asArray
				collect: [ :each | (self methodRowAt: each) ifNil: [ self classRowAt: each ] ]
				thenSelect: [ :each | each notNil and: [ each change isNil ] ])
]

{ #category : #querying }
GtPharoUpgradeKeyTable >> send: aSelector by: aMethodRecord to: aReceiverName reached: aKey [
	^ (self
		lookupOf: aSelector
		sentBy: aMethodRecord
		to: aReceiverName
		after: #old) ifNil: [ false ] ifNotNil: [ :found | found key = aKey ]
]

{ #category : #initialization }
GtPharoUpgradeKeyTable >> setImages: aDictionary origin: anOrigin diff: aDiff footprint: aFootprint [
	images := aDictionary.
	snapshots := OrderedDictionary new.
	aDictionary
		keysAndValuesDo: [ :aRole :anImage | snapshots at: aRole put: anImage snapshot ].
	origin := anOrigin.
	diff := aDiff.
	footprint := aFootprint
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> snapshotAt: aRole [
	^ snapshots at: aRole
]

{ #category : #sources }
GtPharoUpgradeKeyTable >> sourceDiffFrom: aRole key: aKey to: anotherRole key: anotherKey [
	^ GtPharoUpgradeSourceDiff
		table: self
		from: aRole
		key: aKey
		to: anotherRole
		key: anotherKey
]

{ #category : #computing }
GtPharoUpgradeKeyTable >> stateOf: aKey subject: aSubject in: aRole [
	"The lookup facts are for the new base: what a class without its own method inherits there, and the alias target of a gone class name, also for the methods of that class"

	| snapshot record state |
	snapshot := self snapshotAt: aRole.
	record := aSubject = #method
			ifTrue: [ snapshot methodAt: aKey ]
			ifFalse: [ snapshot classAt: aKey ].
	state := GtPharoUpgradeKeyState role: aRole record: record.
	state
		isDeprecated: (record notNil and: [ snapshot isDeprecatedPackage: record packageName ]).
	(record notNil or: [ aRole ~= #new ]) ifTrue: [ ^ state ].
	aSubject = #class
		ifTrue: [ state aliasTarget: (snapshot aliasTargetOf: aKey) ]
		ifFalse: [ | aMethodRecord |
			aMethodRecord := self anyMethodRecordAt: aKey.
			state inheritedFrom: (snapshot inheritedMethodFor: aMethodRecord).
			(snapshot isAliasOnly: aMethodRecord className)
				ifTrue: [ state aliasTarget: (snapshot aliasTargetOf: aMethodRecord className) ] ].
	^ state
]

{ #category : #accessing }
GtPharoUpgradeKeyTable >> surfaceRows [
	"The rows reached from GT's side: the footprint and the dependence surface"

	^ self rows
		select: [ :each | each entries notEmpty or: [ surfaceKeys includes: each key ] ]
]

{ #category : #sources }
GtPharoUpgradeKeyTable >> textOf: aKey in: aRole [
	"The source of a method, fetched from its image on first use; the definition of a class; nil when the image does not have the key"

	| record |
	record := self recordAt: aKey in: aRole.
	record ifNil: [ ^ nil ].
	^ (GtPharoUpgradeMethodRecord isMethodKey: aKey)
		ifTrue: [ (self imageAt: aRole) sourceAt: aKey ]
		ifFalse: [ record definitionDescription ]
]
