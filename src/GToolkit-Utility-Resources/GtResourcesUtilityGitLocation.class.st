"
I search for a resource (file or directory) in Iceberg repositories directory:
{{gtExample:GtResourcesUtilityExamples>>#basicIcebergLocation|previewExpanded=true|noCode}}


"
Class {
	#name : #GtResourcesUtilityGitLocation,
	#superclass : #GtResourcesUtilityLocation,
	#category : #'GToolkit-Utility-Resources-Locations'
}

{ #category : #initialization }
GtResourcesUtilityGitLocation class >> defaultPriority [
	^ 10
]

{ #category : #printing }
GtResourcesUtilityGitLocation >> printOn: aStream [
	aStream nextPutAll: 'Iceberg repositories directory'
]

{ #category : #accessing }
GtResourcesUtilityGitLocation >> resourceAtPath: aStringOrPath [
	"Search the path in Iceberg repositories."
	<return: #GtResourcesUtilityLocationResult>	
	
	^ self resultForPath: aStringOrPath in: Smalltalk repositoriesLocation
]
