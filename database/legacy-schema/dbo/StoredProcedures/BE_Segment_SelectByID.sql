






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Segment_SelectByID]

@segmentId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT segments.* , industries.industryName FROM segments
		Inner join industries
		on industries.industryId = segments.industryId
	 where segmentId=@segmentId


END

GO

