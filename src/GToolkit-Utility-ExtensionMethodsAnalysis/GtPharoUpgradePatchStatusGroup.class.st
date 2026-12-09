"
I am a group of gtPharoPatch: statuses (GtPharoUpgradePatchStatus), grouped also by status and by pragma argument.
"
Class {
	#name : #GtPharoUpgradePatchStatusGroup,
	#superclass : #GtPharoUpgradeGroup,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #accessing }
GtPharoUpgradePatchStatusGroup class >> defaultTitle [
	^ 'gtPharoPatch statuses'
]

{ #category : #views }
GtPharoUpgradePatchStatusGroup class >> itemColumns [
	^ {{'Method'.
			[ :each | each key ].
			nil}.
		{'gtPharoPatch:'.
			[ :each | each patchArgument ].
			120}.
		{'Original'.
			[ :each | each originalKey ifNil: [ each markerKind ] ].
			nil}}
]

{ #category : #grouping }
GtPharoUpgradePatchStatusGroup >> byPatchArgument [
	^ self groupsBy: [ :each | each patchArgument ]
]

{ #category : #grouping }
GtPharoUpgradePatchStatusGroup >> byStatus [
	^ self
		groupsAt: GtPharoUpgradePatchStatus statusesByImportance
		by: [ :each | each status ]
]

{ #category : #views }
GtPharoUpgradePatchStatusGroup >> gtByPatchArgumentFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By gtPharoPatch:'
		priority: 5
		question: 'Which gtPharoPatch: arguments do these patches have?'
		groups: self byPatchArgument
]

{ #category : #views }
GtPharoUpgradePatchStatusGroup >> gtByStatusFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By status'
		priority: 4
		question: 'What happens in the new Pharo to the originals of these patches?'
		groups: self byStatus
]
