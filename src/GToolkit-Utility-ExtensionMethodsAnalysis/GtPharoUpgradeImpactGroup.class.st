"
I am a group of impacts (GtPharoUpgradeImpact), grouped also by risk, rule, GT element and root cause.
"
Class {
	#name : #GtPharoUpgradeImpactGroup,
	#superclass : #GtPharoUpgradeGroup,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #accessing }
GtPharoUpgradeImpactGroup class >> defaultTitle [
	^ 'Impacts'
]

{ #category : #views }
GtPharoUpgradeImpactGroup class >> itemColumns [
	^ {{'Pharo key'.
			[ :each | each key asString ].
			nil}.
		{'Risk'.
			[ :each | each risk ].
			100}.
		{'Rule'.
			[ :each | each ruleName ].
			140}.
		{'GT key'.
			[ :each | each gtKey ].
			nil}.
		{'Why'.
			[ :each | each reason ].
			nil}}
]

{ #category : #grouping }
GtPharoUpgradeImpactGroup >> byGtElement [
	^ self groupsBy: [ :each | each footprintKey ]
]

{ #category : #grouping }
GtPharoUpgradeImpactGroup >> byRisk [
	^ (self groupsAt: GtPharoUpgradeImpact risks by: [ :each | each risk ])
		reject: [ :each | each isEmpty ]
]

{ #category : #grouping }
GtPharoUpgradeImpactGroup >> byRootCause [
	^ self groupsBy: [ :each | each rootCause ]
]

{ #category : #grouping }
GtPharoUpgradeImpactGroup >> byRule [
	^ self groupsBy: [ :each | each ruleName ]
]

{ #category : #views }
GtPharoUpgradeImpactGroup >> gtByGtElementFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By GT element'
		priority: 6
		question: 'Which GT code or fork do these impacts hit?'
		groups: self byGtElement
]

{ #category : #views }
GtPharoUpgradeImpactGroup >> gtByRiskFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By risk'
		priority: 4
		question: 'Which risks do these impacts have?'
		groups: self byRisk
]

{ #category : #views }
GtPharoUpgradeImpactGroup >> gtByRootCauseFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By root cause'
		priority: 7
		question: 'Which root causes do the rules give for these impacts?'
		groups: self byRootCause
]

{ #category : #views }
GtPharoUpgradeImpactGroup >> gtByRuleFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By rule'
		priority: 5
		question: 'Which rules found these impacts?'
		groups: self byRule
]
