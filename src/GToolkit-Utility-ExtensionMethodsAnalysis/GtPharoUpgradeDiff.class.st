"
I am the complete diff between two snapshots: methods, classes and packages added, removed or changed, each change with its grade. Protocol-only changes and trait-provided methods are not changes.
"
Class {
	#name : #GtPharoUpgradeDiff,
	#superclass : #Object,
	#instVars : [
		'oldSnapshot',
		'newSnapshot',
		'changes',
		'changesByKey'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeDiff class >> from: anOldSnapshot to: aNewSnapshot [
	^ self new
		oldSnapshot: anOldSnapshot;
		newSnapshot: aNewSnapshot;
		compute;
		yourself
]

{ #category : #computing }
GtPharoUpgradeDiff >> addChangeFrom: anOldRecord to: aNewRecord subject: aSubject key: aKey [
	(GtPharoUpgradeChange
		from: anOldRecord
		to: aNewRecord
		subject: aSubject
		key: aKey) ifNotNil: [ :aChange | changes add: aChange ]
]

{ #category : #accessing }
GtPharoUpgradeDiff >> changeAt: aKey subject: aSubject [
	"Indexed per subject: an Association key hashes on its key only, here the subject"

	changesByKey
		ifNil: [ changesByKey := Dictionary new.
			changes
				do: [ :each | 
					(changesByKey at: each subject ifAbsentPut: [ Dictionary new ])
						at: each key
						put: each ] ].
	^ (changesByKey at: aSubject ifAbsent: [ ^ nil ]) at: aKey ifAbsent: [ nil ]
]

{ #category : #accessing }
GtPharoUpgradeDiff >> changes [
	^ GtPharoUpgradeChangeGroup withAll: changes
]

{ #category : #computing }
GtPharoUpgradeDiff >> compute [
	changes := OrderedCollection new.
	self computeMethodChanges.
	self computeClassChanges.
	self computePackageChanges.
	changes sort: [ :a :b | a key asString <= b key asString ]
]

{ #category : #computing }
GtPharoUpgradeDiff >> computeClassChanges [
	oldSnapshot classes
		keysAndValuesDo: [ :aName :anOld | 
			self
				addChangeFrom: anOld
				to: (newSnapshot classAt: aName)
				subject: #class
				key: aName ].
	newSnapshot classes
		keysAndValuesDo: [ :aName :aNew | 
			(oldSnapshot classAt: aName)
				ifNil: [ self
						addChangeFrom: nil
						to: aNew
						subject: #class
						key: aName ] ]
]

{ #category : #computing }
GtPharoUpgradeDiff >> computeMethodChanges [
	oldSnapshot methods
		keysAndValuesDo: [ :aKey :anOld | 
			self
				addChangeFrom: anOld
				to: (newSnapshot methodAt: aKey)
				subject: #method
				key: aKey ].
	newSnapshot methods
		keysAndValuesDo: [ :aKey :aNew | 
			(oldSnapshot methodAt: aKey)
				ifNil: [ self
						addChangeFrom: nil
						to: aNew
						subject: #method
						key: aKey ] ]
]

{ #category : #computing }
GtPharoUpgradeDiff >> computePackageChanges [
	(oldSnapshot packages reject: [ :each | newSnapshot includesPackage: each ])
		do: [ :each | 
			changes
				add: (GtPharoUpgradeChange
						kind: #removed
						subject: #package
						key: each
						old: each
						new: nil) ].
	(newSnapshot packages reject: [ :each | oldSnapshot includesPackage: each ])
		do: [ :each | 
			changes
				add: (GtPharoUpgradeChange
						kind: #added
						subject: #package
						key: each
						old: nil
						new: each) ]
]

{ #category : #views }
GtPharoUpgradeDiff >> gtChangesByPackageFor: aView [
	<gtView>
	^ (GtPharoUpgradeChangeGroup treeIn: aView groups: [ self changes byPackage ])
		title: 'By package';
		priority: 1;
		question: 'What did Pharo change, by package, and is each change real?';
		expandAll;
		yourself
]

{ #category : #sources }
GtPharoUpgradeDiff >> isFormattingOnly: anOldSource versus: aNewSource [
	"AST equality ignores comments: a comment-only change counts as formatting only"

	(anOldSource isNil or: [ aNewSource isNil ]) ifTrue: [ ^ false ].
	^ [ (RBParser parseMethod: anOldSource) = (RBParser parseMethod: aNewSource) ]
		on: Error
		do: [ false ]
]

{ #category : #sources }
GtPharoUpgradeDiff >> markFormattingOnlyFrom: anOldImage to: aNewImage [
	| modified |
	modified := self methodChanges
			select: [ :each | each kind = #modified and: [ each isReal ] ].
	anOldImage ensureSourcesForKeys: (modified collect: #key).
	aNewImage ensureSourcesForKeys: (modified collect: #key).
	modified
		do: [ :each | 
			(self
				isFormattingOnly: (anOldImage sourceAt: each key)
				versus: (aNewImage sourceAt: each key))
				ifTrue: [ each grade: #formattingOnly ] ]
]

{ #category : #accessing }
GtPharoUpgradeDiff >> methodChanges [
	^ self changes select: [ :each | each isMethod ]
]

{ #category : #accessing }
GtPharoUpgradeDiff >> newSnapshot [
	^ newSnapshot
]

{ #category : #accessing }
GtPharoUpgradeDiff >> newSnapshot: aSnapshot [
	newSnapshot := aSnapshot
]

{ #category : #accessing }
GtPharoUpgradeDiff >> oldSnapshot [
	^ oldSnapshot
]

{ #category : #accessing }
GtPharoUpgradeDiff >> oldSnapshot: aSnapshot [
	oldSnapshot := aSnapshot
]

{ #category : #printing }
GtPharoUpgradeDiff >> printOn: aStream [
	aStream
		nextPutAll: 'Pharo diff ';
		nextPutAll: oldSnapshot label;
		nextPutAll: ' -> ';
		nextPutAll: newSnapshot label;
		nextPutAll: ': ';
		print: changes size;
		nextPutAll: ' changes'
]
