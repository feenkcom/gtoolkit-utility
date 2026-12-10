"
I am everything GT changes in a Pharo base image, computed from the old base snapshot, the GT image snapshot and the package origins. ""GT-changed"" means absent from the old base or different from it, whatever package holds the code. The replaced packages bring all their methods, changed or not, so the rules see every key the fork reload touches.
"
Class {
	#name : #GtPharoUpgradeFootprint,
	#superclass : #Object,
	#instVars : [
		'baseSnapshot',
		'gtSnapshot',
		'origin',
		'entries',
		'entriesByKey'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeFootprint class >> base: aBaseSnapshot gt: aGtSnapshot origin: anOrigin [
	^ self new
		baseSnapshot: aBaseSnapshot;
		gtSnapshot: aGtSnapshot;
		origin: anOrigin;
		compute;
		yourself
]

{ #category : #private }
GtPharoUpgradeFootprint >> add: aKind gtRecord: aGtRecord base: aBaseRecord [
	^ self
		add: aKind
		key: aGtRecord key
		gt: aGtRecord
		base: aBaseRecord
		package: aGtRecord packageName
]

{ #category : #private }
GtPharoUpgradeFootprint >> add: aKind key: aKey gt: aGtRecord base: aBaseRecord package: aPackageName [
	| entry |
	entry := GtPharoUpgradeFootprintEntry new
			kind: aKind;
			key: aKey;
			gtRecord: aGtRecord;
			baseRecord: aBaseRecord;
			packageName: aPackageName asSymbol;
			origin: (origin originOf: aPackageName);
			repositoryName: (origin repositoryDescriptionOf: aPackageName);
			yourself.
	entries add: entry.
	(entriesByKey at: aKey ifAbsentPut: [ OrderedCollection new ]) add: entry.
	^ entry
]

{ #category : #accessing }
GtPharoUpgradeFootprint >> baseSnapshot [
	^ baseSnapshot
]

{ #category : #accessing }
GtPharoUpgradeFootprint >> baseSnapshot: aSnapshot [
	baseSnapshot := aSnapshot
]

{ #category : #computing }
GtPharoUpgradeFootprint >> compute [
	entries := OrderedCollection new.
	entriesByKey := Dictionary new.
	self computeReplacedPackages.
	gtSnapshot methods do: [ :each | self computeMethod: each ].
	self computeClassRedefinitions.
	self computeRemovedByGt
]

{ #category : #computing }
GtPharoUpgradeFootprint >> computeClassRedefinitions [
	baseSnapshot classes
		do: [ :aBaseRecord | 
			(gtSnapshot classAt: aBaseRecord name)
				ifNotNil: [ :aGtRecord | 
					((aGtRecord hasSameDefinitionAs: aBaseRecord)
						and: [ aGtRecord hasSamePlaceAs: aBaseRecord ])
						ifFalse: [ self
								add: #classRedefinition
								key: aBaseRecord name
								gt: aGtRecord
								base: aBaseRecord
								package: aGtRecord packageName ] ] ]
]

{ #category : #computing }
GtPharoUpgradeFootprint >> computeMethod: aGtRecord [
	| baseRecord |
	baseRecord := baseSnapshot methodAt: aGtRecord key.
	(self isReplacedPackageMethod: aGtRecord base: baseRecord)
		ifTrue: [ ^ self
				add: #replacedPackageMethod
				gtRecord: aGtRecord
				base: baseRecord ].
	baseRecord ifNotNil: [ ^ self computeMethod: aGtRecord onBaseKey: baseRecord ].
	(baseSnapshot classAt: aGtRecord className)
		ifNotNil: [ self computeMethodAddedToBaseClass: aGtRecord ]
]

{ #category : #computing }
GtPharoUpgradeFootprint >> computeMethod: aGtRecord onBaseKey: aBaseRecord [
	(origin isGtPackage: aGtRecord packageName)
		ifTrue: [ ^ self
				add: #replacement
				gtRecord: aGtRecord
				base: aBaseRecord ].
	(aGtRecord hasSameSourceAs: aBaseRecord)
		ifFalse: [ self
				add: #inPlaceModification
				gtRecord: aGtRecord
				base: aBaseRecord ]
]

{ #category : #computing }
GtPharoUpgradeFootprint >> computeMethodAddedToBaseClass: aGtRecord [
	| inherited |
	inherited := baseSnapshot inheritedMethodFor: aGtRecord in: baseSnapshot.
	^ (self
		add: (self kindOfAddition: aGtRecord overriding: inherited)
		gtRecord: aGtRecord
		base: inherited)
		overriddenKey: (inherited ifNotNil: [ inherited key ]);
		yourself
]

{ #category : #computing }
GtPharoUpgradeFootprint >> computeRemovedByGt [
	self computeRemovedPackages.
	self computeRemovedClasses.
	self computeRemovedMethods
]

{ #category : #computing }
GtPharoUpgradeFootprint >> computeRemovedClasses [
	"A class of a package GT removed is covered by the package entry"

	(baseSnapshot classes
		select: [ :aRecord | 
			(gtSnapshot classAt: aRecord name) isNil
				and: [ gtSnapshot includesPackage: aRecord packageName ] ])
		do: [ :aRecord | 
			self
				add: #removedByGt
				key: aRecord name
				gt: nil
				base: aRecord
				package: aRecord packageName ]
]

{ #category : #computing }
GtPharoUpgradeFootprint >> computeRemovedMethods [
	"A method of a class GT removed is covered by the class or package entry"

	(baseSnapshot methods
		select: [ :aRecord | 
			(gtSnapshot methodAt: aRecord key) isNil
				and: [ (gtSnapshot classAt: aRecord className) notNil ] ])
		do: [ :aRecord | 
			self
				add: #removedByGt
				key: aRecord key
				gt: nil
				base: aRecord
				package: aRecord packageName ]
]

{ #category : #computing }
GtPharoUpgradeFootprint >> computeRemovedPackages [
	(baseSnapshot packages reject: [ :each | gtSnapshot includesPackage: each ])
		do: [ :each | 
			self
				add: #removedByGt
				key: each
				gt: nil
				base: each
				package: each ]
]

{ #category : #computing }
GtPharoUpgradeFootprint >> computeReplacedPackages [
	(gtSnapshot packages select: [ :each | origin isReplacedPackage: each ])
		do: [ :each | 
			self
				add: #replacedPackage
				key: each
				gt: each
				base: each
				package: each ]
]

{ #category : #accessing }
GtPharoUpgradeFootprint >> entries [
	^ GtPharoUpgradeFootprintGroup withAll: entries
]

{ #category : #accessing }
GtPharoUpgradeFootprint >> entriesAt: aKey [
	^ entriesByKey at: aKey ifAbsent: [ #() ]
]

{ #category : #accessing }
GtPharoUpgradeFootprint >> entriesOfKind: aKind [
	^ (self entries select: [ :each | each kind = aKind ])
		title: aKind;
		yourself
]

{ #category : #views }
GtPharoUpgradeFootprint >> gtByKindFor: aView [
	<gtView>
	^ (GtPharoUpgradeFootprintGroup
		treeIn: aView
		groups: [ (self entries sorted: [ :a :b | a key asString <= b key asString ]) byKind ])
		title: 'By kind';
		priority: 1;
		question: 'What does GT change in Pharo, by mechanism?';
		yourself
]

{ #category : #accessing }
GtPharoUpgradeFootprint >> gtSnapshot [
	^ gtSnapshot
]

{ #category : #accessing }
GtPharoUpgradeFootprint >> gtSnapshot: aSnapshot [
	gtSnapshot := aSnapshot
]

{ #category : #testing }
GtPharoUpgradeFootprint >> isReplacedPackageMethod: aGtRecord base: aBaseRecord [
	^ (origin isReplacedPackage: aGtRecord packageName)
		and: [ aBaseRecord isNil or: [ aBaseRecord packageName = aGtRecord packageName ] ]
]

{ #category : #computing }
GtPharoUpgradeFootprint >> kindOfAddition: aGtRecord overriding: anInheritedRecordOrNil [
	"In a Pharo package, overriding what every class inherits from Object (hash, =, printOn:) is the class's own addition, not a patch of a superclass"

	anInheritedRecordOrNil
		ifNil: [ ^ (origin isGtPackage: aGtRecord packageName)
				ifTrue: [ #addedToBaseClass ]
				ifFalse: [ #inPlaceAddition ] ].
	^ ((origin isGtPackage: aGtRecord packageName) not
		and: [ #(#Object #ProtoObject) includes: anInheritedRecordOrNil className ])
		ifTrue: [ #inPlaceAddition ]
		ifFalse: [ #subclassOverride ]
]

{ #category : #accessing }
GtPharoUpgradeFootprint >> origin [
	^ origin
]

{ #category : #accessing }
GtPharoUpgradeFootprint >> origin: anOrigin [
	origin := anOrigin
]

{ #category : #printing }
GtPharoUpgradeFootprint >> printOn: aStream [
	aStream
		nextPutAll: 'GT footprint: ';
		print: entries size;
		nextPutAll: ' entries'
]
