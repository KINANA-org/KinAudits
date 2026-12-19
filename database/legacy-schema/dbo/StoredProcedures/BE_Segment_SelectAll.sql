






CREATE PROCEDURE [dbo].[BE_Segment_SelectAll]
AS
	SET NOCOUNT ON;
SELECT        segments.*, industries.industryName
FROM            industries INNER JOIN
                         segments ON industries.industryId = segments.industryId

GO

