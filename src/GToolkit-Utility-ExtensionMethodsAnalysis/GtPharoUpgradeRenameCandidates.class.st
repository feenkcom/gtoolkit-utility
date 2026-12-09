"
I propose rename candidates for a class Pharo removed without leaving its name as an alias: the classes new in the new base whose selectors (both sides) overlap most with the removed class's, scored by Jaccard. Aliases decide renames (Renamed rule); I am only the fallback the workbench shows next to a removal, for a human to confirm. Siblings can score as high as the real rename.
"
Class {
	#name : #GtPharoUpgradeRenameCandidates,
	#superclass : #Object,
	#instVars : [
		'table',
		'selectorsByClass',
		'addedClassNames'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #accessing }
GtPharoUpgradeRenameCandidates class >> maximumCandidates [
	^ 3
]

{ #category : #accessing }
GtPharoUpgradeRenameCandidates class >> minimumScore [
	^ 0.5
]

{ #category : #'instance creation' }
GtPharoUpgradeRenameCandidates class >> table: aKeyTable [
	^ self new setTable: aKeyTable
]

{ #category : #querying }
GtPharoUpgradeRenameCandidates >> addedClassNames [
	"Classes the new base has and the old base does not"

	^ addedClassNames
		ifNil: [ addedClassNames := ((table snapshotAt: #new) classes
					reject: [ :each | ((table snapshotAt: #old) classAt: each name) notNil ])
					collect: [ :each | each name ] ]
]

{ #category : #querying }
GtPharoUpgradeRenameCandidates >> candidatesFor: aClassName [
	"Best first, at most maximumCandidates, none below minimumScore"

	| removedSelectors scored |
	removedSelectors := self selectorsOf: aClassName after: #old.
	removedSelectors ifEmpty: [ ^ #() ].
	scored := self addedClassNames
			collect: [ :each | 
				GtPharoUpgradeRenameCandidate
					removedName: aClassName
					candidateName: each
					score: (self
							jaccardOf: removedSelectors
							and: (self selectorsOf: each after: #new)) ].
	scored := (scored select: [ :each | each score >= self class minimumScore ])
			asSortedCollection: [ :a :b | a score >= b score ].
	^ (scored first: (scored size min: self class maximumCandidates)) asArray
]

{ #category : #querying }
GtPharoUpgradeRenameCandidates >> jaccardOf: aSet and: anotherSet [
	| shared all |
	shared := aSet count: [ :each | anotherSet includes: each ].
	all := aSet size + anotherSet size - shared.
	^ all = 0 ifTrue: [ 0 ] ifFalse: [ shared / all ]
]

{ #category : #querying }
GtPharoUpgradeRenameCandidates >> selectorIndexOf: aSnapshot [
	| index |
	index := Dictionary new.
	aSnapshot methods
		do: [ :each | 
			(index at: each className asSymbol ifAbsentPut: [ Set new ])
				add: (each isMeta
						ifTrue: [ 'class ' , each selector ]
						ifFalse: [ each selector asString ]) ].
	^ index
]

{ #category : #querying }
GtPharoUpgradeRenameCandidates >> selectorsOf: aClassName after: aRole [
	"Both sides: class-side selectors are prefixed with 'class '"

	^ (selectorsByClass
		at: aRole
		ifAbsentPut: [ self selectorIndexOf: (table snapshotAt: aRole) ])
		at: aClassName asSymbol
		ifAbsent: [ Set new ]
]

{ #category : #initialization }
GtPharoUpgradeRenameCandidates >> setTable: aKeyTable [
	table := aKeyTable.
	selectorsByClass := Dictionary new
]
