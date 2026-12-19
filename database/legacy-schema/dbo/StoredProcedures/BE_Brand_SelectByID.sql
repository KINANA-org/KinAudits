






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Brand_SelectByID] 
	@brandId bigint
AS
BEGIN
	SET NOCOUNT ON;

  
	SELECT brands.*,segments.industryId FROM brands 
	Inner JOin segments on segments.segmentId= brands.segmentId

	where brandId=@brandId
END

GO

