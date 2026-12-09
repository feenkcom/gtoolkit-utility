"
Conflict: Pharo modified or removed a method that GT replaces or modifies in place, or changed the definition of a class GT redefines (with the 3-way text of GtPharoUpgradeClassMerge). Excluded: GT already equals the new Pharo (a backport), packages GT replaces with a fork (Lost change), a removed method the class still inherits (Inherited now), and a removed class whose name stays as an alias and the methods of such a class (Renamed, #overwritesTargetMethod).
"
Class {
	#name : #GtPharoUpgradeConflictRule,
	#superclass : #GtPharoUpgradeRule,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #testing }
GtPharoUpgradeConflictRule >> impactsOn: aRow [
	"A removed class whose name stays as an alias is Renamed, and so are the methods of that class (#overwritesTargetMethod); a removed method the class still inherits is Inherited now"

	| entry |
	(aRow hasRealChangeOfKind: #(#modified #removed)) ifFalse: [ ^ #() ].
	((self isInReplacedPackage: aRow)
		or: [ (aRow is: #gt sameAs: #new)
				or: [ (aRow stateAt: #new) inheritedFrom notNil
						or: [ (aRow stateAt: #new) aliasTarget notNil ] ] ]) ifTrue: [ ^ #() ].
	entry := aRow
			entryOfKind: #(#replacement #inPlaceModification #classRedefinition).
	entry ifNil: [ ^ #() ].
	^ {self
			impactOn: aRow
			rule: entry kind
			reason: (self reasonFor: aRow entry: entry)}
]

{ #category : #printing }
GtPharoUpgradeConflictRule >> patchDescriptionOf: anEntry [
	anEntry kind = #replacement
		ifTrue: [ ^ 'replaces (' , anEntry packageName , ')' ].
	anEntry kind = #inPlaceModification ifTrue: [ ^ 'modifies in place' ].
	^ 'redefines (' , anEntry packageName , ')'
]

{ #category : #printing }
GtPharoUpgradeConflictRule >> reasonFor: aRow entry: anEntry [
	(aRow isClass and: [ aRow isPresentIn: #new ])
		ifTrue: [ ^ 'Pharo changed the class GT ' , (self patchDescriptionOf: anEntry)
				, '. 3-way: ' , (GtPharoUpgradeClassMerge row: aRow) description ].
	^ 'Pharo ' , aRow change kind , ' the ' , aRow subject , ' that GT '
		, (self patchDescriptionOf: anEntry)
		, (aRow change kind = #removed
				ifTrue: [ ': after the upgrade GT''s version brings it back' ]
				ifFalse: [ ': after the upgrade GT''s version drops the Pharo change' ])
]

{ #category : #accessing }
GtPharoUpgradeConflictRule >> risk [
	^ #conflict
]
