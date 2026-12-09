"
I am the inventory of GT code that depends on the Pharo version, linked to the method keys it explains: gtPharoPatch: pragmas with a version argument (#Pharo12), packages *ForPharo<N> and *Pharo<N>Stubs, baseline methods applyPatch...InPharo<N>, and forPharo<N> methods with their senders. The footprint is taken in GT on the old base, so these say where GT will load other code on the new base. load-patches.st is not parsed.
"
Class {
	#name : #GtPharoUpgradeVersionCode,
	#superclass : #Object,
	#instVars : [
		'table',
		'items',
		'itemsByKey'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeVersionCode class >> table: aKeyTable [
	^ self new setTable: aKeyTable
]

{ #category : #matching }
GtPharoUpgradeVersionCode class >> versionsIn: aString [
	"The Pharo<N> names in aString, e.g. 'Pharo14 Pharo13' for fastForPharo14:forPharo13:"

	^ ' '
		join: ((aString allRegexMatches: '[Pp]haro\d+')
				collect: [ :each | 'Pharo' , (each allButFirst: 5) ])
]

{ #category : #computing }
GtPharoUpgradeVersionCode >> baselinePatchItems [
	"applyPatchForPharo12StubsInPharo14 explains the methods of the packages its middle part names"

	^ (table gtChangedMethods values select: [ :each | self isBaselinePatch: each ])
		asArray
		collect: [ :each | 
			GtPharoUpgradeVersionCodeItem
				kind: #baselinePatch
				subject: each key
				versions: (self class versionsIn: each selector)
				linkedKeys: {each key} , (self keysOfPackagesNamedIn: each selector) ]
]

{ #category : #views }
GtPharoUpgradeVersionCode >> gtItemsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Version-specific code';
		priority: 1;
		question: 'Which GT code depends on the Pharo version, and which methods does it explain?';
		items: [ items ];
		column: 'Kind'
			text: [ :each | each kind ]
			width: 110;
		column: 'GT code' text: [ :each | each subject ];
		column: 'Versions'
			text: [ :each | each versions ]
			width: 160;
		column: 'Linked methods'
			text: [ :each | each linkedKeys size ]
			width: 100
]

{ #category : #querying }
GtPharoUpgradeVersionCode >> isBaselinePatch: aMethodRecord [
	^ (aMethodRecord className beginsWith: 'BaselineOf')
		and: [ aMethodRecord selector matchesRegex: 'applyPatch.*InPharo\d+.*' ]
]

{ #category : #accessing }
GtPharoUpgradeVersionCode >> items [
	^ items
]

{ #category : #accessing }
GtPharoUpgradeVersionCode >> itemsLinkedTo: aKey [
	itemsByKey
		ifNil: [ itemsByKey := Dictionary new.
			items
				do: [ :anItem | 
					anItem linkedKeys
						do: [ :each | (itemsByKey at: each ifAbsentPut: [ OrderedCollection new ]) add: anItem ] ] ].
	^ itemsByKey at: aKey ifAbsent: [ #() ]
]

{ #category : #computing }
GtPharoUpgradeVersionCode >> keysInPackage: aPackageName [
	^ (table gtChangedMethods values
		select: [ :each | each packageName = aPackageName ])
		collect: [ :each | each key ]
]

{ #category : #computing }
GtPharoUpgradeVersionCode >> keysOfPackagesNamedIn: aSelector [
	"applyPatchForPharo12StubsInPharo14 names the packages with Pharo12Stubs in their name"

	| named |
	named := (aSelector asString copyReplaceAll: 'applyPatchFor' with: '')
			copyUpToSubstring: 'InPharo'.
	named size < 4 ifTrue: [ ^ #() ].
	^ (table gtSnapshot packages
		select: [ :each | (each copyWithout: $-) includesSubstring: named ]) asArray
		flatCollect: [ :each | self keysInPackage: each ]
]

{ #category : #computing }
GtPharoUpgradeVersionCode >> patchPragmaItems [
	^ (table gtChangedMethods values
		select: [ :each | 
			each patchArgument notNil
				and: [ (self class versionsIn: each patchArgument) notEmpty ] ]) asArray
		collect: [ :each | 
			GtPharoUpgradeVersionCodeItem
				kind: #patchPragma
				subject: each key
				versions: (self class versionsIn: each patchArgument)
				linkedKeys: {each key} ]
]

{ #category : #printing }
GtPharoUpgradeVersionCode >> printOn: aStream [
	aStream
		nextPutAll: 'Version-specific GT code (';
		print: items size;
		nextPutAll: ' items)'
]

{ #category : #initialization }
GtPharoUpgradeVersionCode >> setTable: aKeyTable [
	table := aKeyTable.
	items := self patchPragmaItems , self versionPackageItems
			, self baselinePatchItems , self versionBranchItems
]

{ #category : #computing }
GtPharoUpgradeVersionCode >> versionBranchItems [
	"Methods such as fastForPharo14:forPharo13:forPharo12: explain their senders; baseline patches are items of their own"

	^ (table gtChangedMethods values
		select: [ :each | 
			(each selector matchesRegex: '.*[Ff]orPharo\d+.*')
				and: [ (self isBaselinePatch: each) not ] ]) asArray
		collect: [ :each | 
			GtPharoUpgradeVersionCodeItem
				kind: #versionBranch
				subject: each key
				versions: (self class versionsIn: each selector)
				linkedKeys: {each key} , (table gtSendersOf: each selector) asArray ]
]

{ #category : #computing }
GtPharoUpgradeVersionCode >> versionPackageItems [
	^ (self versionPackageNames asSortedCollection
		collect: [ :aPackageName | 
			GtPharoUpgradeVersionCodeItem
				kind: #versionPackage
				subject: aPackageName asString
				versions: (self class versionsIn: aPackageName)
				linkedKeys: (self keysInPackage: aPackageName) ]) asArray
]

{ #category : #computing }
GtPharoUpgradeVersionCode >> versionPackageNames [
	^ table gtSnapshot packages
		select: [ :each | 
			(each matchesRegex: '.*ForPharo\d+.*')
				or: [ each matchesRegex: '.*Pharo\d+Stubs.*' ] ]
]
